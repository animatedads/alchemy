"""Host-only overlay qualification, no production source changes.
Architecture Tom Dyer; implementation ChatGPT."""
import os, sys, pathlib, subprocess, tempfile, shutil, hashlib
P=pathlib.Path
here=P(__file__).resolve().parent
repo=P(os.environ["ALCHEMY_REPO_ROOT"])
previous=repo/"packages/imap_cluster_retest_v0.1-dev1/retest.py"
source=previous.read_text()
boundary='with tempfile.TemporaryDirectory(prefix="imap-cluster-retest-") as tmp:'
assert source.count(boundary)==1
sys.argv=["retest.py","regression","current"]
ns={}
exec(compile(source.split(boundary,1)[0],str(previous),"exec"),ns)
with tempfile.TemporaryDirectory(prefix="imap-transition-") as tmp:
    root=P(tmp)/"imap"; shutil.copytree(ns["base"],root)
    original=root/"src/ImapSmtpMembershipState.cls"
    raw=original.read_bytes()
    assert hashlib.sha1(b"blob "+str(len(raw)).encode()+b"\0"+raw).hexdigest()=="b7a23730f3a96a477ea2218a621f7aa9f5751cf9"
    for name in ("ImapMembershipTypes.cls","ImapMembershipTransition.cls","ImapSmtpMembershipState.cls"):
        shutil.copy2(here/name,root/"src"/name)
    provider=root/"src/ImapSmtpWritableProvider.cls"
    provider.write_text(provider.read_text()+'\n::requires "ImapMembershipTypes.cls"\n')
    shutil.copy2(here/"test_transition.rex",root/"tests/test_transition.rex")
    env=ns["env_for"](root)
    print("RUN 31 pure transition tests",flush=True)
    subprocess.run(["rexx","tests/test_transition.rex"],cwd=root,env=env,check=True,timeout=60)
    for t in ns["spec"]["tests"]:
        print("RUN",t["name"],flush=True)
        subprocess.run(t["argv"],cwd=root,env=env,check=True,timeout=t["timeout_seconds"])
        print("PASS",t["name"],flush=True)
    print("PASS overlay IMAP current dependencies and all eight mandatory suites",flush=True)
