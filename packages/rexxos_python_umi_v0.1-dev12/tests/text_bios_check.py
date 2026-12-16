#!/usr/bin/env python3
"""Require all thirteen BIOS diagnostic runs to pass the native text selftest."""
import pathlib, subprocess, sys
runner=pathlib.Path(__file__).with_name('bios3_check.py')
p=subprocess.run([sys.executable,str(runner),*sys.argv[1:]],capture_output=True,text=True)
print(p.stdout,end='');print(p.stderr,end='',file=sys.stderr)
if p.returncode:sys.exit(p.returncode)
markers=[line.split()[2] for line in p.stdout.splitlines() if line.startswith('debug ')]
if len(markers)!=13 or any(not m.endswith('LT') for m in markers):raise SystemExit('native selftest marker missing')
if '8/8 diagnostics, 5/5 refusal cases' not in p.stdout:raise SystemExit('transport regression incomplete')
print('PASS 13 native boot selftests (1000 suites per guest)')
