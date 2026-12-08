#!/usr/bin/env python3
"""Linux integration regression: isolated namespace, real files, RSS and exact digest.
Only the Python oracle reads separately, in bounded chunks; the ooRexx worker uses native crypto."""
import hashlib, os, pathlib, subprocess, tempfile

worker = pathlib.Path(__file__).resolve().with_suffix(".rex")

def run(mib):
    size = mib * 1024 * 1024 + 13
    with tempfile.TemporaryDirectory(prefix="storage-native-hash-") as tmp:
        file = pathlib.Path(tmp) / "binary source.dat"
        with file.open("wb") as stream:
            stream.write(bytes(range(256)) * 256)
            for offset in [1024 * 1024 - 3, size // 2, size - 7]:
                stream.seek(offset)
                stream.write(b"\x00\xffAZ\x00\x01\x7f")
            stream.truncate(size)
        expected = hashlib.sha256()
        with file.open("rb") as stream:
            for block in iter(lambda: stream.read(65536), b""):
                expected.update(block)
        # ooRexx command-line arguments are a single string: pass path with spaces intact.
        with subprocess.Popen([os.environ.get("REXX_BIN", "rexx"), str(worker), str(file)],
                              cwd=tmp, stdout=subprocess.PIPE, stderr=subprocess.PIPE, text=True) as proc:
            _, status, usage = os.wait4(proc.pid, 0)
            proc.returncode = os.waitstatus_to_exitcode(status)
            stdout, stderr = proc.communicate()
        if proc.returncode or stdout.strip() != f"{size} {expected.hexdigest()}":
            raise RuntimeError(f"native file hash failure rc={proc.returncode}: {stdout} {stderr}")
        rss = usage.ru_maxrss / 1024
        print(f"PASS real {mib} MiB + 13 bytes: matching SHA-256; peak RSS {rss:.1f} MiB", flush=True)
        return rss

if __name__ == "__main__":
    first = run(8)
    second = run(256)
    if second - first > 32:
        raise SystemExit(f"FAIL peak RSS growth {second-first:.1f} MiB")
    print(f"PASS native bounded file hashing: peak RSS growth {second-first:.1f} MiB")
