# run.py -- runs each timing program with the path of its own plugin, read from that plugin's integration.json. python3 run.py [name ...]
# Architecture: Tom Dyer. Code: Claude (Sonnet 5.6), 2026-12-31. ALCHEMY_REPO_ROOT names the repository; TIMING_CALLS cuts the number of calls.
import json, os, subprocess, sys
here = os.path.dirname(os.path.abspath(__file__))
root = os.environ.get('ALCHEMY_REPO_ROOT') or os.path.abspath(os.path.join(here, '..', '..'))
pk = os.path.join(root, 'packages')
PLUGINS = {'rules': 'oorexx_cornerman_rules_v0.1-dev27', 'vat': 'oorexx_cornerman_vat_v0.1-dev11', 'effects': 'oorexx_cornerman_effects_v0.1-dev7',
           'cases': 'oorexx_cornerman_cases_v0.1-dev6', 'grounds': 'oorexx_cornerman_grounds_v0.1-dev10', 'sheet': 'oorexx_cornerman_sheet_v0.1-dev2'}
PROGRAMS = [('t_rules', 'rules'), ('t_vat', 'vat'), ('t_effects', 'effects'), ('t_cases', 'cases'), ('t_grounds', 'grounds'), ('t_sheet', 'sheet'),
            ('l_vat', 'vat'), ('l_cases', 'cases'), ('l_grounds', 'grounds'), ('l_sheet', 'sheet')]
# an older effects or rules version that a plugin's own manifest names is replaced by the one that is timed here: all figures are of one set
NEWER = {'oorexx_cornerman_rules_v0.1-dev25': PLUGINS['rules'], 'oorexx_cornerman_effects_v0.1-dev3': PLUGINS['effects']}
bad = 0
for program, plugin in PROGRAMS:
    if sys.argv[1:] and program not in sys.argv[1:]:
        continue
    folder = os.path.join(pk, PLUGINS[plugin])
    v = json.load(open(os.path.join(folder, 'integration.json')))['environment']
    def full(x):
        x = x.replace('${PACKAGE_ROOT}', folder).replace('${REPO_ROOT}', root)
        for old, new in NEWER.items():
            x = x.replace(old, new)
        return x
    path = [full(x) for x in v['rexx_path']['entries']]
    missing = [x for x in path if not os.path.isdir(x)]
    if missing:
        print('FAIL', program, 'not there:', ' '.join(missing)); bad += 1; continue
    env = dict(os.environ)
    for k, x in v['set'].items():
        env[k] = full(x) + (':' + os.environ['LD_LIBRARY_PATH'] if k == 'LD_LIBRARY_PATH' and os.environ.get('LD_LIBRARY_PATH') else '')
    env['REXX_PATH'] = ':'.join([here] + path + ([os.environ['REXX_PATH']] if os.environ.get('REXX_PATH') else []))
    r = subprocess.run(['rexx', os.path.join(here, program + '.rex')], env=env, cwd=here, capture_output=True, text=True, timeout=1500)
    print('== %s (%s) status %d' % (program, PLUGINS[plugin], r.returncode))
    print(r.stdout.rstrip())
    if r.returncode != 0:
        print(r.stderr[-1500:]); bad += 1
    sys.stdout.flush()
print('PROGRAMS failed', bad)
sys.exit(1 if bad else 0)
