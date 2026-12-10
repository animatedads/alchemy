"""Host-only test runner; not an MI launcher. Architecture Tom Dyer, code ChatGPT."""
import hashlib
import os
from pathlib import Path
import subprocess
import sys
import tempfile

if len(sys.argv) != 4:
    sys.exit("Usage: run_grid8_probe.py GRID_EMULATOR_CLS REXX_EXECUTABLE SIP_NATIVE_BUILD_DIR")
source, rexx, native = (Path(p).resolve() for p in sys.argv[1:])
raw = source.read_bytes()
blob = hashlib.sha1(b"blob " + str(len(raw)).encode() + b"\0" + raw).hexdigest()
if blob != "3aef5bbcd69843315c65d9719530b1de643f878b":
    sys.exit("Wrong grid dev8 source blob: " + blob)
start = raw.index(b"::class MiSecurityManager public\n")
end = raw.index(b"\n::routine mkdirs public", start)
manager = raw[start:end].rstrip() + b"\n"
with tempfile.TemporaryDirectory(prefix="sip-grid8-probe-") as work:
    (Path(work) / "MiSecurityManagerExtract.cls").write_bytes(manager)
    env = os.environ.copy()
    env["REXX_PATH"] = os.pathsep.join([work, str(rexx.parent), env.get("REXX_PATH", "")]).rstrip(os.pathsep)
    env["LD_LIBRARY_PATH"] = os.pathsep.join([str(native), str(rexx.parent.parent / "lib"), env.get("LD_LIBRARY_PATH", "")]).rstrip(os.pathsep)
    probe = Path(__file__).resolve().parent.parent / "tests" / "grid8_native_probe.rex"
    sys.exit(subprocess.run([str(rexx), str(probe)], env=env, check=False).returncode)
