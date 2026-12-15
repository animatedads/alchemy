#!/usr/bin/env python3
"""Build a single immutable bank guest artifact set, once per parent/residency.
Architecture Tom Dyer; implementation ChatGPT. Build-time tool, no runtime Python.
"""
import argparse
import hashlib
import importlib.util
from pathlib import Path
import tempfile
from preloaded_elf import prepare

def main():
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument("dev37",type=Path)
    p.add_argument("--heap",type=int,default=16)
    p.add_argument("--ram",type=int,default=40)
    p.add_argument("--scratch",type=Path,help="Existing private directory with enough disk space")
    a=p.parse_args()
    if not 4<=a.heap<=64 or not 32<=a.ram<=1024: p.error("invalid heap/RAM")
    scratch=a.scratch.resolve(strict=True) if a.scratch else None
    work=Path(tempfile.mkdtemp(prefix="umi-bank-build-",dir=scratch))
    print("Private build root:",work,flush=True)
    spec=importlib.util.spec_from_file_location("pool",Path(__file__).with_name("mi-pool-test.py"))
    pool=importlib.util.module_from_spec(spec);spec.loader.exec_module(pool)
    guest,out=pool.build(a.dev37.resolve(strict=True),work,a.heap,bank_mode=True)
    template,stub=prepare(out/"guest.elf64",out,a.ram)
    manifest=out/"bank-profile.txt"
    manifest.write_text(f"UMIBUNDLE1\n{a.ram}\n{a.heap}\n")
    items=[manifest,guest,out/"guest.elf64",template,stub]
    with (out/"bank-artifacts.sha256").open("x") as f:
        for path in items:
            with path.open("rb") as src:
                h=hashlib.sha256()
                for b in iter(lambda:src.read(1048576),b""): h.update(b)
            f.write(h.hexdigest()+"  "+path.name+"\n")
            path.chmod(0o400)
    (out/"bank-artifacts.sha256").chmod(0o400)
    print("BUNDLE:",out,flush=True)
    print((out/"bank-artifacts.sha256").read_text(),end="")
    print("Use a fresh build/template for each parent MI and exact residency label.")
if __name__=="__main__": main()
