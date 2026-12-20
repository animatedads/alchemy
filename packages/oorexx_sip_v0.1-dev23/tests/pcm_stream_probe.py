"""Independent SIP/RTP peer: nonzero PCMU and PCMA audio, strict media admission."""
import hashlib
import os
from pathlib import Path
import queue
import re
import socket
import struct
import subprocess
import threading
import time

HERE = Path(__file__).resolve().parent
BACKEND = os.environ.get("SIP_CRYPTO_BACKEND", "native")

def decode(code, pt):
    if pt == 0:
        u = code ^ 255
        v = ((u & 15) * 8 + 132) << ((u >> 4) & 7)
        return 132-v if u & 128 else v-132
    a = code ^ 0x55
    seg = (a >> 4) & 7
    v = (a & 15) * 16
    v = v+8 if seg == 0 else (v+264) << (seg-1)
    return v if a & 128 else -v

def suite(pt):
    prefix = [os.environ["REXX"]]
    if BACKEND != "native":
        prefix.append(str(HERE.parent / "examples/accelerated_start.rex"))
    prefix.append(str(HERE / "pcm_stream_server.rex"))
    with subprocess.Popen(prefix, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True) as proc:
        q = queue.Queue()
        def drain():
            for line in proc.stdout:
                q.put(line.strip())
            q.put(None)
        threading.Thread(target=drain, daemon=True).start()
        lines = []
        def wait(marker):
            end = time.monotonic()+12
            while time.monotonic()<end:
                line=q.get(timeout=max(.01,end-time.monotonic()))
                if line is None:
                    raise RuntimeError("SIP process exited: " + "\n".join(lines))
                print(line, flush=True)
                lines.append(line)
                if line.startswith(marker):
                    return line
            raise RuntimeError("timeout waiting for "+marker)
        try:
            peer=("127.0.0.1",int(wait("READY ").split()[1]))
            with socket.socket(socket.AF_INET,socket.SOCK_DGRAM) as sip, socket.socket(socket.AF_INET,socket.SOCK_DGRAM) as rtp, socket.socket(socket.AF_INET,socket.SOCK_DGRAM) as spoof:
                for s in (sip,rtp,spoof):
                    s.bind(("127.0.0.1",0)); s.settimeout(5)
                local=sip.getsockname()[1]; mp=rtp.getsockname()[1]
                uri="sip:oorexx@127.0.0.1"; cid=f"pcm-stream-{pt}"
                base_from="<sip:1001@127.0.0.1>;tag=peer"
                base_to="<sip:oorexx@127.0.0.1>"
                sdp=(f"v=0\r\no=peer 1 1 IN IP4 127.0.0.1\r\ns=peer\r\nc=IN IP4 127.0.0.1\r\nt=0 0\r\nm=audio {mp} RTP/AVP {pt}\r\na=rtpmap:{pt} {'PCMU' if pt==0 else 'PCMA'}/8000\r\n")
                def request(method, seq, branch, to=base_to, auth="", body=""):
                    h=[f"{method} {uri} SIP/2.0",f"Via: SIP/2.0/UDP 127.0.0.1:{local};branch=z9hG4bK{branch};rport",
                       "Max-Forwards: 70",f"To: {to}",f"From: {base_from}",f"Call-ID: {cid}",f"CSeq: {seq} {method}",
                       f"Contact: <sip:1001@127.0.0.1:{local}>"]
                    if auth: h.append("Authorization: "+auth)
                    if body: h.append("Content-Type: application/sdp")
                    h.append(f"Content-Length: {len(body)}")
                    sip.sendto(("\r\n".join(h)+"\r\n\r\n"+body).encode(),peer)
                def receive(status):
                    data,src=sip.recvfrom(65535)
                    assert src==peer and data.startswith(f"SIP/2.0 {status} ".encode()),data
                    return data.decode("latin1")
                request("INVITE",1,"first",body=sdp)
                challenge=receive(401)
                nonce=re.search(r'nonce="([^"]+)"',challenge).group(1)
                H=lambda s: hashlib.sha256(s.encode()).hexdigest()
                ha1=H("1001:pcm-stream-test:fixture-only"); ha2=H("INVITE:"+uri)
                digest=H(f"{ha1}:{nonce}:00000001:fixture:auth:{ha2}")
                auth=(f'Digest username="1001", realm="pcm-stream-test", nonce="{nonce}", uri="{uri}", '
                      f'response="{digest}", algorithm=SHA-256, qop=auth, nc=00000001, cnonce="fixture"')
                request("INVITE",2,"second",auth=auth,body=sdp)
                receive(100); ok=receive(200)
                to=re.search(r"(?mi)^To: (.+)\r$",ok).group(1)
                port,selected=map(int,re.search(r"(?m)^m=audio (\d+) RTP/AVP (\d+)\r$",ok).groups())
                assert selected==pt
                dest=("127.0.0.1",port)
                request("ACK",2,"wrong",to=base_to+";tag=wrong")
                wait("WRONG_ACK_SEEN")
                request("ACK",2,"right",to=to)
                wait("STREAM_READY")
                codes=([0xff,0xfe,0xfd,0x9f,0xaf,0xbf] if pt==0 else [0xd5,0xd4,0xd7,0xfa,0xea,0xba])
                def packet(seq,code,ssrc=0x12345678,padding=False):
                    return (struct.pack("!BBHII",0xa0 if padding else 0x80,pt,seq,seq*160,ssrc)
                            + bytes([code])*160 + (b"\0\0\0\4" if padding else b""))
                spoof.sendto(packet(99,codes[0]),dest)
                rtp.sendto(packet(1,codes[0]),dest)
                rtp.sendto(packet(98,codes[0],ssrc=0x22345678),dest)
                for seq in range(2,7):
                    rtp.sendto(packet(seq,codes[seq-1],padding=seq==6),dest)
                # A real signalling request while the independent media activity runs.
                request("OPTIONS",50,"options",to=to)
                receive(200)
                packets=[]
                for _ in range(9):
                    p,src=rtp.recvfrom(65535)
                    assert src==dest and len(p)==172
                    ver,typ,seq,ts,ssrc=struct.unpack("!BBHII",p[:12])
                    assert ver==0x80 and typ==pt
                    packets.append((time.monotonic(),seq,ts,ssrc,p[12:]))
                for a,b in zip(packets,packets[1:]):
                    assert (b[1]-a[1])%65536==1 and (b[2]-a[2])%2**32==160 and a[3]==b[3]
                # Quantized nonzero waveforms (not merely silence).
                for p,wanted in zip(packets[:5],[0,1000,-1000,2000,-2000]):
                    values=[decode(x,pt) for x in p[4]]
                    assert len(set(values))==1 and abs(values[0]-wanted)<=40, (pt,wanted,values[0])
                for p,code in zip(packets[5:8],codes[3:]):
                    assert all(decode(x,pt)==decode(code,pt) for x in p[4]),(pt,code,p[4][:5])
                last=[decode(x,pt) for x in packets[8][4]]
                assert abs(last[0]-1000)<=40 and all(abs(x)<=8 for x in last[80:])
                gaps=[(b[0]-a[0])*1000 for a,b in zip(packets,packets[1:])]
                # Local scheduler jitter is permitted; no burst and bounded test.
                assert sum(gaps)>=120 and max(gaps)<500,gaps
                print(f"PASS independent {BACKEND} PT{pt} 9 packets, nonzero PCM and echo; elapsed {sum(gaps):.1f} ms")
                wait("MEDIA_DONE")
                request("BYE",3,"bye",to=to)
                receive(200)
                wait("PASS SIP DUPLEX PCM STREAM")
                assert proc.wait(timeout=5)==0
        finally:
            if proc.poll() is None:
                proc.kill(); proc.wait()

for payload in (0,8):
    suite(payload)
