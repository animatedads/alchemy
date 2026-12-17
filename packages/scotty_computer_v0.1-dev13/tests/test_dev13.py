"""Dev13: Rasen Falcon mail through Computer, under the agent's own principal (Tom, 17 Dec 2026: "give it back
computer sending mail").  Architecture: Tom Dyer.  Coding: Claude (Opus 5.5).
"""
import contextlib
import io
import json
import os
from pathlib import Path
import subprocess
import sys
import tempfile
import time
import unittest
from unittest.mock import patch

SRC = Path(__file__).resolve().parents[1] / 'src'
sys.path.insert(0, str(SRC))
import ComputerActions as c


class MailBase(unittest.TestCase):
    sender = 'CODEX-PC'

    def setUp(self):
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        self.root = Path(tmp.name)
        self.cfg = self.root / 'cfg'
        (self.cfg / 'scotty-computer').mkdir(parents=True)
        env = patch.dict(os.environ, {'XDG_CONFIG_HOME': str(self.cfg), 'HOME': str(self.root)})
        env.start()
        self.addCleanup(env.stop)
        self.log = self.root / 'server.log'
        portfile = self.root / 'port'
        self.proc = subprocess.Popen([sys.executable, str(Path(__file__).parent / 'fake_mailbox.py'), str(portfile),
                                      str(self.log), self.sender])
        self.addCleanup(self.proc.kill)
        for _ in range(50):
            if portfile.exists() and portfile.read_text():
                break
            time.sleep(0.1)
        self.port = portfile.read_text()
        self.token = self.root / 'codex.token'
        self.token.write_text('secret-codex-token\n')
        self.token.chmod(0o600)
        self.conf = self.cfg / 'scotty-computer' / 'mailbox.conf'
        self.conf.write_text(f'url=http://127.0.0.1:{self.port}/mcp\nprincipal=CODEX-PC\ntoken_file={self.token}\n')

    def run_mail(self, text):
        out = io.StringIO()
        with contextlib.redirect_stdout(out):
            try:
                rc = c.execute('MAIL', text)
            except c.ComputerError as e:
                return e.status, out.getvalue() + str(e)
        return rc, out.getvalue()

    def calls(self):
        return [json.loads(l) for l in self.log.read_text().splitlines()] if self.log.exists() else []


class TestMail(MailBase):
    def test_check_lists_only_my_unread(self):
        rc, out = self.run_mail('check my mailbox')
        self.assertEqual(rc, 0)
        self.assertIn('MAILBOX CODEX-PC: 1 unread', out)
        self.assertIn('REQ-00000101', out)
        self.assertNotIn('REQ-00000102', out)
        self.assertNotIn('REQ-00000103', out)

    def test_check_json(self):
        rc, out = self.run_mail('--json check my mailbox')
        j = json.loads(out)
        self.assertEqual((rc, j['schema'], j['count']), (0, 'scotty.computer.mail/1', 1))

    def test_show_whole_body(self):
        rc, out = self.run_mail('show request REQ-00000101')
        self.assertEqual(rc, 0)
        self.assertIn('BODY-BEGIN\nPlease run toolcheck.\nLine two.\nBODY-END', out)

    def test_show_unknown(self):
        rc, out = self.run_mail('show request REQ-00009999')
        self.assertEqual(rc, 1)
        self.assertIn('NOT_FOUND', out)

    def test_reply_from_file_confirms_identity_and_records_no_body(self):
        f = self.root / 'report.txt'
        f.write_text('Report: toolcheck PASS\n')
        rc, out = self.run_mail(f'reply to REQ-00000101 with file {f} subject "toolcheck: PASS"')
        self.assertEqual(rc, 0, out)
        self.assertIn('REPLIED REQ-00000201 to REQ-00000101', out)
        self.assertIn('IDENTITY CODEX-PC (confirmed by the server)', out)
        call = [x for x in self.calls() if x['tool'] == 'project.request.reply'][0]
        self.assertEqual(call['args'], {'requestId': 'REQ-00000101', 'body': 'Report: toolcheck PASS\n',
                                        'subject': 'toolcheck: PASS'})
        sent = (self.cfg / 'scotty-computer' / 'mail-sent.jsonl').read_text()
        self.assertIn('"kind": "reply"', sent)
        self.assertNotIn('toolcheck PASS', sent)

    def test_send_mail(self):
        f = self.root / 'b.txt'
        f.write_text('hello')
        rc, out = self.run_mail(f'send mail to CLAUDE in lane alchemytest subject "hi" with file {f}')
        self.assertEqual(rc, 0, out)
        call = [x for x in self.calls() if x['tool'] == 'project.request.create'][0]
        self.assertEqual(call['args']['recipientId'], 'CLAUDE')
        self.assertEqual(call['args']['componentId'], 'alchemytest')

    def test_mark_read(self):
        rc, out = self.run_mail('mark request REQ-00000101 read')
        self.assertEqual(rc, 0)
        self.assertIn('MARKED_READ REQ-00000101 by CODEX-PC', out)

    def test_whoami_never_prints_token(self):
        rc, out = self.run_mail('mailbox whoami')
        self.assertEqual(rc, 0)
        self.assertIn('principal=CODEX-PC', out)
        self.assertNotIn('secret-codex-token', out)

    def test_body_rules(self):
        big = self.root / 'big.txt'
        big.write_text('x' * 60001)
        self.assertEqual(self.run_mail(f'reply to REQ-00000101 with file {big}')[0], 4)
        self.assertEqual(self.run_mail('reply to REQ-00000101 with file report.txt')[0], 2)
        real = self.root / 'r.txt'
        real.write_text('ok')
        link = self.root / 'l.txt'
        link.symlink_to(real)
        self.assertEqual(self.run_mail(f'reply to REQ-00000101 with file {link}')[0], 4)
        self.assertEqual(self.run_mail(f'reply to REQ-00000101 with file {self.root}/none.txt')[0], 3)
        self.assertEqual([x for x in self.calls() if x['tool'] == 'project.request.reply'], [])

    def test_configuration_refusals(self):
        self.token.chmod(0o644)
        rc, out = self.run_mail('check my mailbox')
        self.assertEqual(rc, 4)
        self.assertIn('readable by others', out)
        self.token.chmod(0o600)
        self.conf.unlink()
        rc, out = self.run_mail('check my mailbox')
        self.assertEqual(rc, 4)
        self.assertIn('mail is not configured', out)

    def test_wrong_token_is_refused_by_server(self):
        self.token.write_text('wrong')
        self.token.chmod(0o600)
        rc, out = self.run_mail('check my mailbox')
        self.assertEqual(rc, 4)
        self.assertIn('mailbox refused', out)

    def test_grammar(self):
        self.assertEqual(self.run_mail('send everything to everyone')[0], 2)


class TestWrongIdentity(MailBase):
    sender = 'COORDINATOR'

    def test_reply_recorded_as_someone_else_is_loud(self):
        f = self.root / 'report.txt'
        f.write_text('Report')
        rc, out = self.run_mail(f'reply to REQ-00000101 with file {f}')
        self.assertEqual(rc, 4)
        self.assertIn('IDENTITY MISMATCH', out)
        self.assertIn('sent by COORDINATOR, not CODEX-PC', out)


if __name__ == '__main__':
    unittest.main()
