#!/usr/bin/env python3
"""Use actual upstream buffer algorithms in isolated tests, with only the
interpreter-dependent error callback replaced by an explicit test trap."""
import pathlib,sys
src=pathlib.Path(sys.argv[1]).read_text()
for a,b in [('#include "RexxCore.h"','#include <unistd.h>'),('#include "ActivityManager.hpp"',''),('reportException(Error_System_resources);','__builtin_trap();')]:
    if src.count(a)!=1: raise SystemExit('Unexpected upstream buffer source')
    src=src.replace(a,b)
pathlib.Path(sys.argv[2]).write_text(src)
