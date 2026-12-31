"""v0.5.7's runner tests and v0.5.8's crash tests against the version under test.

Three of their tests expect the running version's number in a text (runner.lock, the "started" line). The two files are
read with that one text changed to this version's, so they ask the same of it. Nothing is left out, and each text is
checked to be there as often as it was. Code: Claude (Sonnet 5.6), 2026-12-31.
"""
import os
import types
from pathlib import Path

PACKAGES = Path(os.environ["ALCHEMY_REPO_ROOT"]) / "packages"


def read(rel, old, times):
    path = PACKAGES / rel
    source = path.read_text()
    assert source.count(old) == times, f"{rel} is not as it was: {old!r}"
    m = types.ModuleType("older_" + path.stem)
    m.__file__ = str(path)
    exec(compile(source.replace(old, old.replace(old[old.index("0."):old.index("0.") + 5], "0.5.10")), str(path), "exec"), m.__dict__)
    return m


runner = read("alchemy_autobuild_v0.5.7/tests/test_one_runner.py", ', v0.5.7", ', 2)
mend = read("alchemy_autobuild_v0.5.8/tests/test_mend.py", '"version=0.5.8"', 1)
OneRunner, PutRight = runner.OneRunner, runner.PutRight
for _name, _value in vars(mend).items():
    if isinstance(_value, type) and _name != "Base" and issubclass(_value, mend.Base):
        globals()["Mend" + _name] = _value
