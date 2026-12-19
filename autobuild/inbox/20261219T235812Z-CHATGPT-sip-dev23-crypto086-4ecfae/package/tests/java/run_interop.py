"""Launch two isolated ooRexx processes: SIP UAS and BSF/JAIN-SIP peer."""
import os
from pathlib import Path
import selectors
import socket
import subprocess
import sys

HERE = Path(__file__).resolve().parent
REXX = os.environ["REXX"]
# Only loopback. The peer port is ephemeral; JAIN-SIP requires a nonzero port.
with socket.socket(socket.AF_INET,socket.SOCK_DGRAM) as reserve:
    reserve.bind(("127.0.0.1",0))
    port = reserve.getsockname()[1]
mode = os.environ.get("SIP_TEST_MODE", "normal")
if mode not in ("normal", "loss"):
    raise ValueError("invalid SIP_TEST_MODE")
prefix = [REXX]
backend = os.environ.get("SIP_CRYPTO_BACKEND","native")
if backend != "native":
    prefix += [str(HERE.parent.parent/"examples/accelerated_start.rex")]
with subprocess.Popen(prefix + [str(HERE/"jain_server.rex"),mode],stdout=subprocess.PIPE,
                      stderr=subprocess.STDOUT,text=True) as server:
    try:
        with selectors.DefaultSelector() as sel:
            sel.register(server.stdout,selectors.EVENT_READ)
            if not sel.select(12):
                raise RuntimeError("SIP server did not start")
            ready = server.stdout.readline().strip()
        print(ready,flush=True)
        if not ready.startswith("READY "):
            raise RuntimeError("SIP server did not publish port")
        if sys.argv[1:] == ["--java-diagnostic"]:
            command = [os.environ["JAVA_HOME"]+"/bin/java","-cp",os.environ["CLASSPATH"],
                       "alchemy.sip.test.JainSipPeer",ready.split()[1],str(port)]
            marker = "PASS JAIN-SIP UAC wire suite"
        elif not sys.argv[1:]:
            command = [REXX,str(HERE/"jain_bsf_probe.rex"),ready.split()[1],str(port)]
            marker = "PASS BSF4ooRexx JAIN-SIP peer"
        else:
            raise ValueError("unknown mode")
        client = subprocess.run(command,stdout=subprocess.PIPE,stderr=subprocess.STDOUT,text=True,timeout=60)
        print(client.stdout,end="",flush=True)
        if client.returncode != 0 or marker not in client.stdout.splitlines() or "PASS JAIN-SIP actual three-frame RTP audio echo" not in client.stdout.splitlines():
            server.terminate()
            print(server.communicate(timeout=5)[0],end="")
            raise RuntimeError(f"Peer failed ({client.returncode}); required exact marker {marker}")
        out,_=server.communicate(timeout=15)
        print(out,end="",flush=True)
        if mode == "loss" and "PASS three actual JAIN retransmissions and server INVITE timer; no duplicated application state" not in out.splitlines():
            raise RuntimeError("Missing loss/retransmission assertion")
        if os.environ.get("SIP_TEST_ADMISSION") == "zonal" and "PASS JAIN peer used canonical zonal METHOD permission three times" not in out.splitlines():
            raise RuntimeError("Missing zonal admission proof")
        if server.returncode != 0 or "PASS independent peer server state and RTP release" not in out.splitlines() or "PASS JAIN peer media stream joined on BYE" not in out.splitlines():
            raise RuntimeError("SIP server state check failed")
    finally:
        if server.poll() is None:
            server.kill()
            server.wait()
