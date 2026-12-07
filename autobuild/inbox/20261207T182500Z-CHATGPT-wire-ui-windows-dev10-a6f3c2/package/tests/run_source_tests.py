"""Run the retained function-form source checks using stdlib unittest."""
import runpy
import unittest
from pathlib import Path
suite=unittest.TestSuite()
for path in sorted(Path(__file__).parent.glob("test_*.py")):
    module=runpy.run_path(str(path))
    for name,test in sorted(module.items()):
        if name.startswith("test_") and callable(test):
            suite.addTest(unittest.FunctionTestCase(test,description=path.name+":"+name))
raise SystemExit(not unittest.TextTestRunner(verbosity=2).run(suite).wasSuccessful())
