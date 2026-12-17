"""Dev12: the preauthorised policy (REQ-00012119, approved by Tom Dyer 16 Dec 2026).

Architecture: Tom Dyer.  Coding: Claude (Opus 5.5), lane alchemytest.  One test class per acceptance test of the
policy's section 13 (test 9 is the whole earlier suite; test 11 is ALCHEMYTEST's own suite).
"""
import contextlib
import io
import json
import os
from pathlib import Path
import re
import shlex
import signal
import subprocess
import sys
import tempfile
import time
import unittest
from unittest.mock import patch

SRC = Path(__file__).resolve().parents[1] / 'src'
sys.path.insert(0, str(SRC))
import ComputerActions as c
import ComputerJobs as j


class Dev12Base(unittest.TestCase):
    def setUp(self):
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        self.root = Path(tmp.name)
        self.config = self.root / 'cfg'
        self.ssh = self.root / 'sshnode.sh'
        self.ssh.write_text('#!/bin/sh\ncase "$1" in\n  ed209b) user=opc;;\nesac\nprintf \'%s\\n\' "$@" > "$COMPUTER_TRACE"\n')
        self.ssh.chmod(0o700)
        env = patch.dict(os.environ, {'XDG_CONFIG_HOME': str(self.config), 'COMPUTER_TRACE': str(self.root / 'trace'),
                                      'COMPUTER_SSHNODE': str(self.ssh), 'HOME': str(self.root)})
        env.start()
        self.addCleanup(env.stop)
        os.environ.pop('COMPUTER_CALLER', None)
        self.kit = self.root / 'kit'
        self.kit.mkdir()
        self.work = self.root / 'work'
        self.work.mkdir()
        self.children = []
        self.addCleanup(self._reap)

    def _reap(self):
        for proc in self.children:
            with contextlib.suppress(ProcessLookupError, PermissionError):
                os.killpg(proc.pid, signal.SIGKILL)
            with contextlib.suppress(Exception):
                proc.wait(timeout=5)

    def call(self, intent, text):
        buf = io.StringIO()
        with contextlib.redirect_stdout(buf):
            rc = c.execute(intent, text)
        return rc, buf.getvalue()

    def refused(self, intent, text, status=4):
        buf = io.StringIO()
        with self.assertRaises(c.ComputerError) as ex, contextlib.redirect_stdout(buf):
            c.execute(intent, text)
        self.assertEqual(ex.exception.status, status, str(ex.exception))
        return str(ex.exception), buf.getvalue()

    def token(self, out, label='Computer confirm '):
        found = re.findall(re.escape(label) + r'([A-Za-z0-9_-]{32})', out)
        self.assertTrue(found, out)
        return found[-1]

    def enroll(self, name, argv, options='', remote=False):
        target = 'on ed209b' if remote else 'local'
        rc, draft = self.call('JOBS', 'job draft ' + name + ' ' + target + ' ' + options + ' -- ' + shlex.join(argv))
        self.assertEqual(rc, 3, draft)
        rc, approved = self.call('JOBS', 'job approve ' + self.token(draft, 'job approve ') + ' -- ' + shlex.join(argv))
        self.assertEqual(rc, 3, approved)
        rc, done = self.call('CONFIRM_ACTION', 'confirm ' + self.token(approved))
        self.assertEqual(rc, 0, done)

    def grant(self, name, extra=''):
        rc, preview = self.call('JOBS', 'job policy ' + name + ' preauthorised' + extra)
        self.assertEqual(rc, 3, preview)
        self.assertIn('NOT CHANGED', preview)
        rc, applied = self.call('CONFIRM_ACTION', 'confirm ' + self.token(preview))
        self.assertEqual(rc, 0, applied)
        return re.search(r'grant=(grant-[a-f0-9]{16})', applied).group(1), preview

    def make_script(self, name='suite.py', body='print("suite: 2 passed")\n'):
        path = self.kit / name
        path.write_text(body)
        return path

    def python_job(self, name, script=None, tree=True, cwd=True):
        script = script or self.make_script()
        opts = ('--cwd ' + shlex.quote(str(self.work)) if cwd else '') + ' --timeout 60'
        if tree:
            opts += ' --pin-tree ' + shlex.quote(str(self.kit))
        self.enroll(name, [sys.executable, str(script)], opts)
        return script

    def receipt(self, run_id):
        return json.loads((self.config / 'scotty-computer' / 'jobs' / (run_id + '.json')).read_text())

    def run_id(self, out):
        return re.search(r'run_id=(computer-job-[a-z0-9_-]+-[a-f0-9]{16})', out).group(1)


class T1Eligibility(Dev12Base):
    """1. A grant is refused for each eligibility breach, with the reason."""
    def test_no_working_folder(self):
        self.python_job('nocwd', cwd=False)
        message, out = self.refused('JOBS', 'job policy nocwd preauthorised')
        self.assertIn('cwd', message)
        self.assertIn('CHECK cwd FAIL', out)
        self.assertIn('GRANT_REFUSED', out)

    def test_inline_shell(self):
        self.enroll('inline', ['/bin/sh', '-c', 'echo hi'], '--cwd ' + str(self.work))
        message, out = self.refused('JOBS', 'job policy inline preauthorised')
        self.assertIn('inline-shell', message)
        self.assertIn('-c, -m and stdin forms are refused', out)

    def test_privilege_word(self):
        script = self.make_script('priv.py')
        self.enroll('priv', [sys.executable, str(script), 'sudo'], '--cwd ' + str(self.work))
        message, out = self.refused('JOBS', 'job policy priv preauthorised')
        self.assertIn('privilege', message)
        self.assertIn('privilege change in argv: sudo', out)

    def test_timeout_ceiling(self):
        self.python_job('slowpoke')
        with patch.object(j, 'PREAUTHORISED_MAX_TIMEOUT', 10):
            message, out = self.refused('JOBS', 'job policy slowpoke preauthorised')
        self.assertIn('timeout', message)
        self.assertIn('CHECK timeout FAIL timeout 60 s, ceiling 10 s', out)

    def test_expiry_must_be_future(self):
        self.python_job('dated')
        self.refused('JOBS', 'job policy dated preauthorised --expires 2001-01-01', status=2)

    def test_eligible_job_shows_every_check_and_scope_warning(self):
        self.python_job('ok', tree=False)
        rc, preview = self.call('JOBS', 'job policy ok preauthorised')
        self.assertEqual(rc, 3)
        for check in ('target', 'timeout', 'executable', 'privilege', 'inline-shell', 'cwd', 'script-pin'):
            self.assertIn('CHECK ' + check + ' PASS', preview)
        self.assertIn('POLICY_WARNING=PIN_SCOPE', preview)


class T2UnattendedRun(Dev12Base):
    """2. Grant, then job run: no token; receipt has policy, grant id, caller; journal has the grant."""
    def test_run_without_token(self):
        self.python_job('suite')
        grant, _ = self.grant('suite')
        with patch.dict(os.environ, {'COMPUTER_CALLER': 'ALCHEMYTEST REQ-00099999'}):
            rc, out = self.call('JOBS', 'job run suite')
        self.assertEqual(rc, 0, out)
        self.assertIn('JOB_POLICY_RUN name=suite policy=preauthorised grant=' + grant, out)
        self.assertIn('CALLER=ALCHEMYTEST REQ-00099999', out)
        self.assertNotIn('CONFIRM_RUN=', out)
        self.assertIn('RESULT status=EXITED rc=0', out)
        doc = self.receipt(self.run_id(out))
        self.assertEqual(doc['policy'], 'preauthorised')
        self.assertEqual(doc['grant_id'], grant)
        self.assertEqual(doc['caller'], 'ALCHEMYTEST REQ-00099999')
        journal = (self.config / 'scotty-computer' / j.POLICY_JOURNAL).read_text().splitlines()
        self.assertTrue(any('"action":"GRANT"' in l and grant in l for l in journal), journal)
        self.assertEqual(oct((self.config / 'scotty-computer' / j.POLICY_JOURNAL).stat().st_mode & 0o777), '0o600')


class T3BindingChanges(Dev12Base):
    """3. Each binding change refuses the next run with POLICY_BINDING_CHANGED naming the part."""
    def changed(self, name, part):
        message, out = self.refused('JOBS', 'job run ' + name)
        self.assertIn('POLICY_BINDING_CHANGED', message)
        self.assertIn(part, message)
        self.assertIn('POLICY_BINDING_CHANGED name=' + name, out)

    def test_script_edit(self):
        script = self.python_job('suite', tree=False)
        self.grant('suite')
        script.write_text('print("changed")\n')
        self.changed('suite', 'pinned files')

    def test_executable_change(self):
        exe = self.kit / 'run.sh'
        exe.write_text('#!/bin/sh\necho ok\n')
        exe.chmod(0o700)
        self.enroll('direct', [str(exe)], '--cwd ' + str(self.work))
        self.grant('direct')
        exe.write_text('#!/bin/sh\necho changed\n')
        self.changed('direct', 'executable')

    def test_exception_rule_added(self):
        self.python_job('suite')
        self.grant('suite')
        rc, preview = self.call('JOBS', 'job exception register suite runtime_overrun 5 seconds')
        self.assertEqual(rc, 3)
        self.assertEqual(self.call('CONFIRM_ACTION', 'confirm ' + self.token(preview))[0], 0)
        self.changed('suite', 'exceptions')

    def test_expired_grant(self):
        self.python_job('suite')
        self.grant('suite', ' --expires 2999-01-01')
        state = c.load_state()
        state['job_policies']['suite']['expires'] = '2001-01-01'
        c.save_state(state)
        self.changed('suite', 'expired 2001-01-01')


class T4OneRunAtATime(Dev12Base):
    """4. A second run while one is in flight gives JOB_ALREADY_RUNNING."""
    def test_second_run_refused(self):
        marker = self.root / 'started'
        script = self.make_script('slow.py', 'import pathlib, time\npathlib.Path(%r).write_text("x")\ntime.sleep(4)\n' % str(marker))
        self.python_job('slow', script)
        self.grant('slow')
        proc = subprocess.Popen([sys.executable, str(SRC / 'ComputerActions.py'), '--intent', 'JOBS',
                                 '--hex', 'job run slow'.encode().hex()],
                                stdout=subprocess.PIPE, stderr=subprocess.PIPE, start_new_session=True)
        self.children.append(proc)
        deadline = time.monotonic() + 15
        while not marker.exists() and time.monotonic() < deadline:
            time.sleep(0.05)
        self.assertTrue(marker.exists(), 'the first run never started')
        message, _ = self.refused('JOBS', 'job run slow')
        self.assertIn('JOB_ALREADY_RUNNING name=slow run_id=computer-job-slow-', message)
        out, err = proc.communicate(timeout=30)
        self.assertEqual(proc.returncode, 0, out.decode() + err.decode())
        rc, again = self.call('JOBS', 'job run slow')
        self.assertEqual(rc, 0, again)


class T5Revoke(Dev12Base):
    """5. job policy NAME manual revokes at once (T4); the next run previews; journalled."""
    def test_revoke_without_confirmation(self):
        self.python_job('suite')
        grant, _ = self.grant('suite')
        rc, out = self.call('JOBS', 'job policy suite manual')
        self.assertEqual(rc, 0, out)
        self.assertIn('JOB_POLICY_APPLIED name=suite mode=manual revoked=preauthorised grant=' + grant, out)
        rc, preview = self.call('JOBS', 'job run suite')
        self.assertEqual(rc, 3)
        self.assertIn('CONFIRM_RUN=', preview)
        journal = (self.config / 'scotty-computer' / j.POLICY_JOURNAL).read_text()
        self.assertIn('"action":"REVOKE"', journal)


class T6Plans(Dev12Base):
    """6. Plan grant needs every step and undo job granted; then plan run has no token; resume still previews."""
    def test_plan_grant_and_unattended_run(self):
        log = self.root / 'order.log'
        for name, rc in (('a', 0), ('b', 0), ('ua', 0)):
            script = self.make_script(name + '.py', 'import sys\nopen(%r, "a").write(%r)\nsys.exit(%d)\n' % (str(log), name + '\n', rc))
            self.python_job(name, script)
        rc, out = self.call('JOBS', 'job plan draft p step a undo ua step b noundo')
        self.assertEqual(rc, 3)
        self.assertEqual(self.call('CONFIRM_ACTION', 'confirm ' + self.token(out, 'NOT REGISTERED until: Computer confirm '))[0], 0)
        self.grant('a')
        self.grant('b')
        message, out = self.refused('JOBS', 'job plan policy p preauthorised')
        self.assertIn('ua', message)
        self.assertIn('CHECK grant FAIL ua', out)
        # The kit changed when b's script was written after a's grant: grant all three on the final tree.
        for name in ('a', 'b', 'ua'):
            self.call('JOBS', 'job policy ' + name + ' manual')
            self.grant(name)
        rc, preview = self.call('JOBS', 'job plan policy p preauthorised')
        self.assertEqual(rc, 3, preview)
        rc, applied = self.call('CONFIRM_ACTION', 'confirm ' + self.token(preview))
        self.assertEqual(rc, 0, applied)
        self.assertIn('PLAN_POLICY_APPLIED name=p mode=preauthorised grant=', applied)
        rc, out = self.call('JOBS', 'job plan run p')
        self.assertEqual(rc, 0, out)
        self.assertIn('PLAN_POLICY_RUN plan=p policy=preauthorised', out)
        self.assertNotIn('CONFIRM_PLAN=', out)
        self.assertIn('PLAN_STATE=COMPLETED', out)
        self.assertEqual(log.read_text().split(), ['a', 'b'])
        receipts = sorted((self.config / 'scotty-computer' / 'jobs').glob('computer-job-a-*.json'))
        self.assertEqual(json.loads(receipts[-1].read_text())['policy'], 'preauthorised-plan')

    def test_failed_plan_resume_still_previews(self):
        log = self.root / 'order.log'
        for name, rc in (('a', 0), ('b', 3)):
            self.python_job(name, self.make_script(name + '.py', 'import sys\nopen(%r, "a").write(%r)\nsys.exit(%d)\n' % (str(log), name + '\n', rc)))
        self.grant('a')
        self.grant('b')
        rc, out = self.call('JOBS', 'job plan draft q step a noundo step b noundo')
        self.assertEqual(self.call('CONFIRM_ACTION', 'confirm ' + self.token(out, 'NOT REGISTERED until: Computer confirm '))[0], 0)
        rc, preview = self.call('JOBS', 'job plan policy q preauthorised')
        self.assertEqual(self.call('CONFIRM_ACTION', 'confirm ' + self.token(preview))[0], 0)
        rc, out = self.call('JOBS', 'job plan run q')
        self.assertNotEqual(rc, 0)
        plan_run = re.search(r'plan_run=(computer-plan-q-[a-f0-9]{16})', out).group(1)
        rc, resume = self.call('JOBS', 'job plan resume ' + plan_run)
        self.assertEqual(rc, 3, resume)
        self.assertIn('Computer confirm ', resume)

    def test_plan_revoke_at_once(self):
        self.python_job('a')
        self.grant('a')
        rc, out = self.call('JOBS', 'job plan draft r step a noundo')
        self.assertEqual(self.call('CONFIRM_ACTION', 'confirm ' + self.token(out, 'NOT REGISTERED until: Computer confirm '))[0], 0)
        rc, preview = self.call('JOBS', 'job plan policy r preauthorised')
        self.assertEqual(self.call('CONFIRM_ACTION', 'confirm ' + self.token(preview))[0], 0)
        rc, out = self.call('JOBS', 'job plan policy r manual')
        self.assertEqual(rc, 0)
        self.assertIn('PLAN_POLICY_APPLIED name=r mode=manual revoked grant=', out)
        rc, preview = self.call('JOBS', 'job plan run r')
        self.assertEqual(rc, 3)
        self.assertIn('CONFIRM_PLAN=', preview)


class T7Remote(Dev12Base):
    """7. A node job (D2) gets a grant with the unpinned-remote-script warning; a changed sshnode.sh refuses."""
    def test_remote_grant_and_adapter_change(self):
        self.enroll('rsuite', ['rexx', '/home/opc/run-tests.rex'], '--timeout 900', remote=True)
        grant, preview = self.grant('rsuite')
        self.assertIn('POLICY_WARNING=REMOTE_SCRIPT_UNPINNED', preview)
        rc, out = self.call('JOBS', 'job run rsuite')
        self.assertEqual(rc, 0, out)
        self.assertIn('policy=preauthorised grant=' + grant, out)
        self.assertIn('run-tests.rex', (self.root / 'trace').read_text())
        self.ssh.write_text(self.ssh.read_text() + '# changed\n')
        message, _ = self.refused('JOBS', 'job run rsuite')
        self.assertIn('sshnode.sh', message)


class T8PolicyList(Dev12Base):
    """8. job policy list shows every grant and its binding state."""
    def test_list(self):
        script = self.python_job('good', tree=False)
        other = self.make_script('other.py')
        self.enroll('bad', [sys.executable, str(other)], '--cwd ' + str(self.work))
        self.enroll('plain', [sys.executable, str(script)], '--cwd ' + str(self.work))
        good, _ = self.grant('good')
        self.grant('bad')
        other.write_text('print("edited")\n')
        rc, out = self.call('JOBS', 'job policy list')
        self.assertEqual(rc, 0)
        self.assertRegex(out, r'POLICY job=good mode=preauthorised grant=' + good + r' .* state=VALID')
        self.assertRegex(out, r'POLICY job=bad mode=preauthorised .* state=BINDING_CHANGED\(pinned files\)')
        self.assertIn('POLICY job=plain mode=manual', out)
        rc, help_text = self.call('JOBS', 'job help')
        self.assertIn('REUSE: Computer job policy NAME preauthorised', help_text)


class T10PinTree(Dev12Base):
    """10. --pin-tree binds a folder: change, add or remove any file refuses the next run naming the tree."""
    def setUp(self):
        super().setUp()
        (self.kit / 'lib').mkdir()
        (self.kit / 'lib' / 'helper.py').write_text('X = 1\n')
        self.python_job('suite')
        self.grant('suite')
        self.assertEqual(self.call('JOBS', 'job run suite')[0], 0)

    def refused_tree(self):
        message, _ = self.refused('JOBS', 'job run suite')
        self.assertIn('pinned trees', message)

    def test_change(self):
        (self.kit / 'lib' / 'helper.py').write_text('X = 2\n')
        self.refused_tree()

    def test_add(self):
        (self.kit / 'lib' / 'new.py').write_text('')
        self.refused_tree()

    def test_remove(self):
        (self.kit / 'lib' / 'helper.py').unlink()
        self.refused_tree()

    def test_job_writes_in_cwd_do_not_break_the_tree(self):
        (self.work / 'output.log').write_text('results')
        self.assertEqual(self.call('JOBS', 'job run suite')[0], 0)

    def test_tree_hash_is_stable_and_ignores_nothing(self):
        first = j._pin_tree(self.kit, c.ComputerError)
        self.assertEqual(first, j._pin_tree(self.kit, c.ComputerError))
        (self.kit / 'lib' / 'helper.py').chmod(0o755)
        self.assertNotEqual(first['sha256'], j._pin_tree(self.kit, c.ComputerError)['sha256'])


class Dev11StateStillReads(Dev12Base):
    """A dev11 definition (no pin_trees key) keeps its sha256, and a repeat-readonly grant still runs."""
    def test_dev11_definition_hash_unchanged(self):
        self.enroll('disk', ['df', '-h'])
        doc = c.load_state()['jobs']['disk']
        self.assertNotIn('pin_trees', doc)
        definition = {k: v for k, v in doc.items() if k not in {'definition_sha256', 'registered_at'}}
        self.assertEqual(j._fingerprint(definition), doc['definition_sha256'])
        rc, preview = self.call('JOBS', 'job policy disk repeat-readonly')
        self.assertEqual(self.call('CONFIRM_ACTION', 'confirm ' + self.token(preview))[0], 0)
        rc, out = self.call('JOBS', 'job run disk')
        self.assertEqual(rc, 0)
        self.assertIn('policy=repeat-readonly', out)
        run = self.run_id(out)
        self.assertEqual(self.receipt(run)['policy'], 'repeat-readonly')


if __name__ == '__main__':
    unittest.main()
