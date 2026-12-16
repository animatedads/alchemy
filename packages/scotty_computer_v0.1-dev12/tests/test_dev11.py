"""Dev11 regressions: controller killed mid-job, and journalled plans.

The kill tests drive the real backend in a separate process and signal its
whole process group, which is what happens when the agent that called
Computer is stopped (for example a Codex session ended by its provider).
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
import ComputerActions as computer


class Dev11Base(unittest.TestCase):
    def setUp(self):
        temp = tempfile.TemporaryDirectory()
        self.addCleanup(temp.cleanup)
        self.root = Path(temp.name)
        self.config = self.root / 'config'
        env = patch.dict(os.environ, {'XDG_CONFIG_HOME': str(self.config)})
        env.start()
        self.addCleanup(env.stop)
        self.log = self.root / 'order.log'
        self.children = []
        self.addCleanup(self._reap)

    def _reap(self):
        for proc in self.children:
            with contextlib.suppress(ProcessLookupError, PermissionError):
                os.killpg(proc.pid, signal.SIGKILL)
            with contextlib.suppress(Exception):
                proc.wait(timeout=5)

    def invoke(self, intent, text):
        out = io.StringIO()
        with contextlib.redirect_stdout(out):
            code = computer.execute(intent, text)
        return code, out.getvalue()

    def fails(self, intent, text, status):
        with self.assertRaises(computer.ComputerError) as caught:
            self.invoke(intent, text)
        self.assertEqual(caught.exception.status, status, str(caught.exception))
        return str(caught.exception)

    def token(self, output, prefix):
        found = re.search(re.escape(prefix) + r'([A-Za-z0-9_-]{32})', output)
        self.assertIsNotNone(found, output)
        return found.group(1)

    def script(self, name, body):
        path = self.root / (name + '.py')
        path.write_text('import pathlib, sys, time\nlog = pathlib.Path(' + repr(str(self.log)) + ')\n' + body)
        return path

    def register(self, name, body, timeout=30):
        args = [sys.executable, str(self.script(name, body))]
        rc, out = self.invoke('JOBS', f'job draft {name} local --timeout {timeout} -- ' + shlex.join(args))
        self.assertEqual(rc, 3, out)
        review = self.token(out, 'job approve ')
        rc, out = self.invoke('JOBS', f'job approve {review} -- ' + shlex.join(args))
        self.assertEqual(rc, 3, out)
        rc, out = self.invoke('CONFIRM_ACTION', 'confirm ' + self.token(out, 'NOT REGISTERED until: Computer confirm '))
        self.assertEqual(rc, 0, out)

    def appender(self, word, rc=0):
        return f"with log.open('a') as f: f.write({word!r} + '\\n')\nsys.exit({rc})\n"

    def order(self):
        return self.log.read_text().split() if self.log.exists() else []

    def background(self, intent, text):
        """Run one Computer backend call as a separate controller process."""
        proc = subprocess.Popen([sys.executable, str(SRC / 'ComputerActions.py'), '--intent', intent,
                                 '--hex', text.encode('utf-8').hex()],
                                stdout=subprocess.PIPE, stderr=subprocess.PIPE, start_new_session=True)
        self.children.append(proc)
        return proc

    def wait_for(self, predicate, seconds=10):
        deadline = time.monotonic() + seconds
        while time.monotonic() < deadline:
            if predicate():
                return True
            time.sleep(0.05)
        return False

    def plan(self, name, spec):
        rc, out = self.invoke('JOBS', f'job plan draft {name} {spec}')
        self.assertEqual(rc, 3, out)
        self.assertIn('NOTHING EXECUTED', out)
        rc, out = self.invoke('CONFIRM_ACTION', 'confirm ' + self.token(out, 'NOT REGISTERED until: Computer confirm '))
        self.assertEqual(rc, 0, out)

    def inflight(self):
        folder = self.config / 'scotty-computer' / 'jobs' / 'inflight'
        return sorted(folder.glob('computer-job-*.json')) if folder.is_dir() else []


@unittest.skipUnless(os.name == 'posix' and Path('/proc/self/stat').exists(), 'POSIX groups and /proc')
class ControllerKilledMidJob(Dev11Base):
    def start_slow_job(self):
        marker = self.root / 'finished.marker'
        self.register('slow', f"time.sleep(3)\npathlib.Path({str(marker)!r}).write_text('done')\n")
        rc, preview = self.invoke('JOBS', 'job run slow')
        self.assertEqual(rc, 3, preview)
        run_id = re.search(r'computer-job-slow-[a-f0-9]{16}', preview).group(0)
        proc = self.background('CONFIRM_ACTION', 'confirm ' + self.token(preview, 'CONFIRM_RUN=Computer confirm '))
        self.assertTrue(self.wait_for(lambda: self.inflight() and json.loads(self.inflight()[0].read_text()).get('status') == 'RUNNING'))
        return proc, run_id, marker

    def test_sigkill_leaves_orphan_that_job_stop_closes(self):
        proc, run_id, marker = self.start_slow_job()
        os.killpg(proc.pid, signal.SIGKILL)          # controller and its group gone, no cleanup possible
        proc.wait(timeout=5)
        rc, out = self.invoke('JOBS', 'job status ' + run_id)
        self.assertEqual(rc, 3, out)
        self.assertIn('RUN_STATE=ORPHANED', out)
        self.assertIn('CHILD_GROUP=ALIVE', out)
        rc, out = self.invoke('JOBS', 'job orphans')
        self.assertEqual(rc, 3, out)
        self.assertIn('ORPHANS=1', out)
        rc, out = self.invoke('JOBS', 'job stop ' + run_id)
        self.assertEqual(rc, 3, out)
        self.assertIn('NOT STOPPED', out)
        rc, out = self.invoke('CONFIRM_ACTION', 'confirm ' + self.token(out, 'Computer confirm '))
        self.assertEqual(rc, 0, out)
        self.assertIn('status=ABANDONED', out)
        time.sleep(3.3)
        self.assertFalse(marker.exists(), 'orphaned job ran to completion after job stop')
        rc, out = self.invoke('JOBS', 'job explain ' + run_id)
        self.assertIn('RESULT status=ABANDONED child_rc=-1', out)
        self.assertEqual(self.inflight(), [])
        self.assertEqual(self.invoke('JOBS', 'job orphans')[0], 0)

    def test_sigterm_stops_group_and_records_interrupted(self):
        proc, run_id, marker = self.start_slow_job()
        os.killpg(proc.pid, signal.SIGTERM)
        _, err = proc.communicate(timeout=10)
        self.assertEqual(proc.returncode, 5, err)
        self.assertIn(b'recorded as INTERRUPTED', err)
        rc, out = self.invoke('JOBS', 'job explain ' + run_id)
        self.assertEqual(rc, 0, out)
        self.assertIn('RESULT status=INTERRUPTED child_rc=143', out)
        time.sleep(3.3)
        self.assertFalse(marker.exists(), 'job kept running after Computer was stopped')
        self.assertEqual(self.inflight(), [])

    def test_stop_refuses_while_controller_alive(self):
        proc, run_id, _ = self.start_slow_job()
        self.fails('JOBS', 'job stop ' + run_id, 4)
        rc, out = self.invoke('JOBS', 'job status ' + run_id)
        self.assertEqual(rc, 0, out)
        self.assertIn('RUN_STATE=RUNNING', out)
        proc.wait(timeout=10)
        rc, out = self.invoke('JOBS', 'job status ' + run_id)
        self.assertIn('RUN_STATE=FINISHED status=EXITED child_rc=0', out)


class PlanTests(Dev11Base):
    def run_plan(self, name):
        rc, preview = self.invoke('JOBS', 'job plan run ' + name)
        self.assertEqual(rc, 3, preview)
        self.assertIn('NOT EXECUTED', preview)
        plan_run = re.search(r'computer-plan-' + name + r'-[a-f0-9]{16}', preview).group(0)
        rc, out = self.invoke('CONFIRM_ACTION', 'confirm ' + self.token(preview, 'CONFIRM_PLAN=Computer confirm '))
        return rc, out, plan_run, preview

    def test_draft_requires_explicit_undo_or_noundo(self):
        self.register('a', self.appender('a'))
        self.fails('JOBS', 'job plan draft p step a', 2)
        self.fails('JOBS', 'job plan draft p step a undo a', 2)
        self.fails('JOBS', 'job plan draft p step a undo missing', 4)

    def test_plan_completes_and_preview_shows_every_command(self):
        self.register('a', self.appender('a'))
        self.register('b', self.appender('b'))
        self.plan('p', 'step a noundo step b noundo')
        rc, out, plan_run, preview = self.run_plan('p')
        self.assertEqual(rc, 0, out)
        self.assertEqual(preview.count('  COMMAND='), 2)
        self.assertIn('PLAN_STATE=COMPLETED', out)
        self.assertEqual(self.order(), ['a', 'b'])
        rc, out = self.invoke('JOBS', 'job plan status ' + plan_run)
        self.assertEqual(rc, 0, out)
        self.assertIn('PLAN_STATE=COMPLETED', out)

    def test_failure_stops_plan_then_rollback_undoes_newest_first(self):
        self.register('a', self.appender('a'))
        self.register('b', self.appender('b', rc=3))
        self.register('c', self.appender('c'))
        self.register('ua', self.appender('undo-a'))
        self.register('ub', self.appender('undo-b'))
        self.plan('p', 'step a undo ua step b undo ub step c noundo')
        rc, out, plan_run, _ = self.run_plan('p')
        self.assertEqual(rc, 5, out)
        self.assertIn('PLAN_STATE=FAILED at STEP 2', out)
        self.assertEqual(self.order(), ['a', 'b'])          # c never ran
        rc, out = self.invoke('JOBS', 'job plan rollback ' + plan_run)
        self.assertEqual(rc, 3, out)
        self.assertLess(out.index('UNDO=ub'), out.index('UNDO=ua'))
        rc, out = self.invoke('CONFIRM_ACTION', 'confirm ' + self.token(out, 'CONFIRM_ROLLBACK=Computer confirm '))
        self.assertEqual(rc, 0, out)
        self.assertIn('PLAN_STATE=ROLLED_BACK', out)
        self.assertEqual(self.order(), ['a', 'b', 'undo-b', 'undo-a'])
        self.fails('JOBS', 'job plan resume ' + plan_run, 4)       # no going forward after rollback

    def test_resume_reruns_only_unfinished_steps(self):
        gate = self.root / 'gate'
        self.register('a', self.appender('a'))
        self.register('b', f"ok = pathlib.Path({str(gate)!r}).exists()\n" + self.appender('b').replace('sys.exit(0)', 'sys.exit(0 if ok else 2)'))
        self.register('c', self.appender('c'))
        self.plan('p', 'step a noundo step b noundo step c noundo')
        rc, out, plan_run, _ = self.run_plan('p')
        self.assertEqual(rc, 5, out)
        gate.write_text('fixed')
        rc, out = self.invoke('JOBS', 'job plan resume ' + plan_run)
        self.assertEqual(rc, 3, out)
        self.assertIn('from STEP 2', out)
        self.assertIn('WARNING=this step was attempted before (FAILED)', out)
        rc, out = self.invoke('CONFIRM_ACTION', 'confirm ' + self.token(out, 'CONFIRM_PLAN=Computer confirm '))
        self.assertEqual(rc, 0, out)
        self.assertEqual(self.order(), ['a', 'b', 'b', 'c'])        # a not repeated

    def test_changed_job_blocks_plan(self):
        self.register('a', self.appender('a'))
        self.plan('p', 'step a noundo')
        rc, preview = self.invoke('JOBS', 'job plan run p')
        self.assertEqual(rc, 3, preview)
        (self.root / 'a.py').write_text('print("changed after the plan preview")\n')
        out = self.fails('CONFIRM_ACTION', 'confirm ' + self.token(preview, 'CONFIRM_PLAN=Computer confirm '), 4)
        self.assertIn('authority changed', out)
        self.assertEqual(self.order(), [])

    def test_dry_run_does_not_journal_fake_success(self):
        self.register('a', self.appender('a'))
        self.plan('p', 'step a noundo')
        rc, preview = self.invoke('JOBS', 'job plan run p')
        with patch.dict(os.environ, {'COMPUTER_DRY_RUN': '1'}):
            self.fails('CONFIRM_ACTION', 'confirm ' + self.token(preview, 'CONFIRM_PLAN=Computer confirm '), 4)


@unittest.skipUnless(os.name == 'posix' and Path('/proc/self/stat').exists(), 'POSIX groups and /proc')
class PlanControllerKilled(Dev11Base):
    def test_sigkill_mid_step_then_stop_then_resume(self):
        marker = self.root / 'slow.done'
        self.register('a', self.appender('a'))
        self.register('slow', f"time.sleep(3)\npathlib.Path({str(marker)!r}).write_text('x')\n" + self.appender('slow'))
        self.register('c', self.appender('c'))
        self.plan('p', 'step a noundo step slow noundo step c noundo')
        rc, preview = self.invoke('JOBS', 'job plan run p')
        plan_run = re.search(r'computer-plan-p-[a-f0-9]{16}', preview).group(0)
        proc = self.background('CONFIRM_ACTION', 'confirm ' + self.token(preview, 'CONFIRM_PLAN=Computer confirm '))
        self.assertTrue(self.wait_for(lambda: any('computer-job-slow-' in p.name for p in self.inflight())
                                      and json.loads(self.inflight()[0].read_text()).get('status') == 'RUNNING'))
        os.killpg(proc.pid, signal.SIGKILL)
        proc.wait(timeout=5)
        rc, out = self.invoke('JOBS', 'job plan status ' + plan_run)
        self.assertEqual(rc, 3, out)
        self.assertIn('PLAN_STATE=INTERRUPTED CONTROLLER=NONE', out)
        orphan = re.search(r'OPEN_RUN=(computer-job-slow-[a-f0-9]{16}) state=ORPHANED', out).group(1)
        self.fails('JOBS', 'job plan resume ' + plan_run, 4)        # open run must be closed first
        rc, out = self.invoke('JOBS', 'job stop ' + orphan)
        rc, out = self.invoke('CONFIRM_ACTION', 'confirm ' + self.token(out, 'Computer confirm '))
        self.assertEqual(rc, 0, out)
        rc, out = self.invoke('JOBS', 'job plan resume ' + plan_run)
        self.assertEqual(rc, 3, out)
        self.assertIn('from STEP 2', out)
        self.assertIn('attempted before (ABANDONED)', out)
        rc, out = self.invoke('CONFIRM_ACTION', 'confirm ' + self.token(out, 'CONFIRM_PLAN=Computer confirm '))
        self.assertEqual(rc, 0, out)
        self.assertEqual(self.order(), ['a', 'slow', 'c'])
        rc, out = self.invoke('JOBS', 'job plan status ' + plan_run)
        self.assertIn('PLAN_STATE=COMPLETED', out)
        self.assertIn('state=ABANDONED', self.invoke('JOBS', 'job explain ' + orphan)[1].replace('status=', 'state='))


if __name__ == '__main__':
    unittest.main()
