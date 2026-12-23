"""Independent DKIM wire verifier for the deterministic test fixture only."""
import base64, hashlib, re, subprocess, sys, tempfile
from pathlib import Path
wire=Path(sys.argv[1]).read_bytes()
pub=sys.argv[2]
def verify(message):
    header,body=message.split(b"\r\n\r\n",1)
    lines=re.split(b"\r\n(?![ \t])",header)
    def canon(line):
        name,value=line.split(b":",1)
        value=re.sub(rb"\r\n[ \t]+",b" ",value)
        value=re.sub(rb"[ \t]+",b" ",value).strip(b" ")
        return name.strip().lower()+b":"+value
    dkim=lines[0]
    assert dkim.lower().startswith(b"dkim-signature:")
    tags=dict((name.strip(),value.strip()) for name,value in
              (item.split(b"=",1) for item in canon(dkim).split(b":",1)[1].split(b";")))
    canonical_body=body
    while canonical_body.endswith(b"\r\n"):
        canonical_body=canonical_body[:-2]
    canonical_body+=b"\r\n"
    if base64.b64encode(hashlib.sha256(canonical_body).digest())!=tags[b"bh"]:
        return False
    remaining=lines[1:]
    data=b""
    for field in tags[b"h"].split(b":"):
        for i in range(len(remaining)-1,-1,-1):
            if remaining[i].split(b":",1)[0].lower()==field:
                data+=canon(remaining.pop(i))+b"\r\n"; break
    data+=canon(re.sub(rb"(?s)(;[ \r\n\t]*b=).*",rb"\1",dkim))
    signature=base64.b64decode(re.sub(rb"\s+",b"",tags[b"b"]))
    with tempfile.TemporaryDirectory() as tmp:
        p=Path(tmp)
        (p/"sig").write_bytes(signature)
        (p/"data").write_bytes(data)
        return subprocess.run(["openssl","dgst","-sha256","-verify",pub,"-signature",str(p/"sig"),str(p/"data")],capture_output=True).returncode==0
assert verify(wire),"RSA DKIM independent verification failed"
headers,body=wire.split(b"\r\n\r\n",1)
assert body and not verify(headers+b"\r\n\r\n"+bytes([body[0]^1])+body[1:]),"tampered body verified"
assert not verify(wire.replace(b"From: Alice",b"From: Mallory")),"tampered header verified"
print("DKIM independent OpenSSL verification + tamper negatives: PASS")
