"""Dev13: Rasen Falcon mail through Computer, under the agent's OWN principal.

Architecture: Tom Dyer.  Coding: Claude (Opus 5.5), 17 December 2026.

Why: an agent whose MCP connector signs in as someone else (Codex's posts as the wrong principal) has no honest way
to answer its orders.  Computer holds the agent's own sign-in, in a mode-600 token file named by mailbox.conf, and
checks the identity on every message it sends: if the server records a different sender, Computer says so loudly
(rc 4) instead of reporting success.

  Computer check my mailbox                       unread requests addressed to me
  Computer show request REQ-00012157              one request, whole body
  Computer mark request REQ-00012157 read
  Computer reply to REQ-00012157 with file /abs/report.txt [subject "S"]
  Computer send mail to PRINCIPAL in lane LANE subject "S" with file /abs/body.txt
  Computer mailbox whoami                         the configured principal, server and token file (never the token)
  --json in front of check / show gives one JSON record.

Bodies come from a file (UTF-8, at most 60000 bytes), never from the command line, so nothing is lost to shell
quoting.  Sending needs no confirmation token: Tom gave the agent its principal, and every message is recorded in
Computer's audit log (content-blind) and in mail-sent.jsonl (ids, sizes, sha256 of the body; no body text).

mailbox.conf, next to state.json (~/.config/scotty-computer/mailbox.conf):
  url=https://rasenfalcon.duckdns.org/mcp
  principal=CODEX-PC
  token_file=/home/hc3/.config/alchemy/codex-pc.token        (mode 600, the token only)
"""
import hashlib
import json
import os
from pathlib import Path
import re
import ssl
import stat
import time
import urllib.error
import urllib.request

MAX_BODY_BYTES = 60000
REQ_RE = r'REQ-\d{4,12}'
PRINCIPAL_RE = r'[A-Z][A-Z0-9_-]{1,31}'
LANE_RE = r'[a-z0-9][a-z0-9._-]{0,63}'
PROTOCOL = '2025-11-25'


def _settings(config_dir, Error):
    path = config_dir() / 'mailbox.conf'
    if not path.exists():
        raise Error(f'mail is not configured: create {path} with url=, principal= and token_file= '
                    '(the agent\'s OWN principal; the token file mode 600)', 4)
    conf = {}
    for line in path.read_text(encoding='utf-8').splitlines():
        line = line.strip()
        if not line or line.startswith('#') or '=' not in line:
            continue
        k, v = line.split('=', 1)
        conf[k.strip()] = os.path.expandvars(os.path.expanduser(v.strip()))
    for key in ('url', 'principal', 'token_file'):
        if not conf.get(key):
            raise Error(f'mailbox.conf has no {key}=', 4)
    if not re.fullmatch(PRINCIPAL_RE, conf['principal']):
        raise Error(f'mailbox.conf principal "{conf["principal"]}" is not a principal name', 4)
    if not conf['url'].startswith('https://') and not conf['url'].startswith('http://127.0.0.1'):
        raise Error('mailbox.conf url must be https:// (http only to 127.0.0.1, for tests)', 4)
    tok = Path(conf['token_file'])
    try:
        st = tok.stat()
    except OSError:
        raise Error(f'token file {tok} is missing', 4) from None
    if stat.S_IMODE(st.st_mode) & 0o077:
        raise Error(f'token file {tok} is readable by others (mode {oct(stat.S_IMODE(st.st_mode))}); chmod 600 it', 4)
    conf['token'] = tok.read_text(encoding='utf-8').strip()
    if not conf['token']:
        raise Error(f'token file {tok} is empty', 4)
    conf['path'] = str(path)
    return conf


def _call(conf, tool, arguments, Error):
    body = json.dumps({'jsonrpc': '2.0', 'id': int(time.time() * 1000) % 1000000000, 'method': 'tools/call',
                       'params': {'name': tool, 'arguments': arguments}}).encode('utf-8')
    req = urllib.request.Request(conf['url'], data=body, method='POST', headers={
        'Content-Type': 'application/json', 'Accept': 'application/json, text/event-stream',
        'MCP-Protocol-Version': PROTOCOL, 'Authorization': 'Bearer ' + conf['token']})
    try:
        with urllib.request.urlopen(req, timeout=60, context=ssl.create_default_context()) as r:
            raw = r.read().decode('utf-8', 'replace')
    except urllib.error.HTTPError as e:
        raise Error(f'mailbox server answered HTTP {e.code} for {tool}', 5) from None
    except (urllib.error.URLError, OSError) as e:
        raise Error(f'mailbox server not reachable for {tool}: {getattr(e, "reason", e)}', 5) from None
    text = raw.strip()
    if not text.startswith('{'):
        # a streamed answer: the last "data:" line carries the JSON-RPC result
        datas = [l[5:].strip() for l in text.splitlines() if l.startswith('data:')]
        text = datas[-1] if datas else text
    try:
        j = json.loads(text)
    except ValueError:
        raise Error(f'unreadable answer from the mailbox server for {tool}: {text[:120]}', 5) from None
    if 'error' in j:
        raise Error(f'mailbox json-rpc error for {tool}: {j["error"].get("message")}', 5)
    result = j.get('result') or {}
    sc = result.get('structuredContent')
    summary = ''
    if result.get('content'):
        summary = str(result['content'][0].get('text', ''))
    if sc is not None:
        if sc.get('ok') is not True:
            raise Error(f'mailbox refused {tool}: {sc.get("code")} {sc.get("detail") or ""}'.strip(), 4)
        return sc.get('value')
    status, _, rest = summary.partition(' ')
    if status != 'OK':
        raise Error(f'mailbox refused {tool}: {summary[:300]}', 4)
    rest = rest.split(':', 1)[1].strip() if ':' in rest else ''
    try:
        return json.loads(rest) if rest.startswith('{') else {}
    except ValueError:
        return {}


def _read_body(path_text, Error):
    p = Path(path_text.strip().strip('"'))
    if not p.is_absolute():
        raise Error('the body file must be an absolute path', 2)
    if p.is_symlink():
        raise Error(f'{p} is a link; give the file itself', 4)
    if not p.is_file():
        raise Error(f'body file {p} does not exist', 3)
    data = p.read_bytes()
    if len(data) > MAX_BODY_BYTES:
        raise Error(f'body file {p} is {len(data)} bytes; at most {MAX_BODY_BYTES}', 4)
    try:
        text = data.decode('utf-8')
    except UnicodeDecodeError:
        raise Error(f'body file {p} is not UTF-8', 4) from None
    if not text.strip():
        raise Error(f'body file {p} is empty', 4)
    return text, hashlib.sha256(data).hexdigest(), len(data)


def _record(config_dir, entry):
    path = config_dir() / 'mail-sent.jsonl'
    path.parent.mkdir(parents=True, exist_ok=True)
    entry['at'] = time.strftime('%Y-%m-%dT%H:%M:%SZ', time.gmtime())
    fd = os.open(str(path), os.O_WRONLY | os.O_CREAT | os.O_APPEND, 0o600)
    with os.fdopen(fd, 'a', encoding='utf-8') as f:
        f.write(json.dumps(entry, sort_keys=True) + '\n')


def _check_sender(conf, value, what, Error):
    sender = (value or {}).get('senderId')
    if sender is None:
        print(f'IDENTITY not confirmed: the server did not return the sender of {what}')
        return
    if sender != conf['principal']:
        raise Error(f'IDENTITY MISMATCH: {what} was recorded as sent by {sender}, not {conf["principal"]}. '
                    f'The token in {conf["token_file"]} belongs to {sender}; stop and tell Tom', 4)
    print(f'IDENTITY {sender} (confirmed by the server)')


def _requests(conf, Error):
    v = _call(conf, 'project.requests.list', {'unreadOnly': True}, Error) or {}
    return [q for q in v.get('requests', []) if q.get('recipientId') == conf['principal']
            and q.get('senderId') != conf['principal'] and str(q.get('readByCaller')) != '1']


def mail(text, config_dir, Error):
    is_json = text.casefold().startswith('--json ')
    t = text[7:].strip() if is_json else text.strip()
    low = t.casefold()

    if low in {'mailbox whoami', 'mail whoami', 'who am i on the mailbox'}:
        conf = _settings(config_dir, Error)
        print(f'MAILBOX principal={conf["principal"]} url={conf["url"]} token_file={conf["token_file"]} config={conf["path"]}')
        return 0

    if low in {'check my mailbox', 'check mailbox', 'check my mail', 'check mail'}:
        conf = _settings(config_dir, Error)
        reqs = _requests(conf, Error)
        reqs.sort(key=lambda q: q.get('occurredAt', ''))
        if is_json:
            print(json.dumps({'schema': 'scotty.computer.mail/1', 'principal': conf['principal'], 'count': len(reqs),
                              'requests': [{k: q.get(k) for k in ('requestId', 'senderId', 'componentId', 'occurredAt',
                                                                   'subject', 'parentRequestId', 'answeredByCaller')}
                                           for q in reqs]}, sort_keys=True))
            return 0
        print(f'MAILBOX {conf["principal"]}: {len(reqs)} unread')
        for q in reqs:
            answered = ' (answered)' if str(q.get('answeredByCaller')) == '1' else ''
            print(f'  {q.get("requestId")}  {q.get("occurredAt", "")[:17]}  from {q.get("senderId")}  '
                  f'lane {q.get("componentId")}{answered}  {q.get("subject") or ""}'.rstrip())
        if reqs:
            print('Next: Computer show request REQ-...; answer with: Computer reply to REQ-... with file /abs/report.txt')
        return 0

    m = re.fullmatch(r'show\s+request\s+(' + REQ_RE + r')', t, re.I)
    if m:
        conf = _settings(config_dir, Error)
        rid = m.group(1).upper()
        v = _call(conf, 'project.requests.list', {}, Error) or {}
        found = [q for q in v.get('requests', []) if q.get('requestId') == rid]
        if not found:
            print(f'NOT_FOUND {rid}: not visible to {conf["principal"]}')
            return 1
        q = found[0]
        if is_json:
            print(json.dumps({'schema': 'scotty.computer.mail/1', 'request': q}, sort_keys=True))
            return 0
        for k in ('requestId', 'senderId', 'recipientId', 'componentId', 'occurredAt', 'parentRequestId', 'subject'):
            print(f'{k}={q.get(k) or ""}')
        print('BODY-BEGIN')
        print(q.get('body') or '')
        print('BODY-END')
        return 0

    m = re.fullmatch(r'mark\s+request\s+(' + REQ_RE + r')\s+(?:as\s+)?read', t, re.I)
    if m:
        conf = _settings(config_dir, Error)
        rid = m.group(1).upper()
        _call(conf, 'project.request.mark_read', {'requestId': rid}, Error)
        print(f'MARKED_READ {rid} by {conf["principal"]}')
        return 0

    m = re.fullmatch(r'reply\s+to\s+(' + REQ_RE + r')\s+with\s+file\s+(.+?)(?:\s+subject\s+"([^"]{1,200})")?', t, re.I)
    if m:
        conf = _settings(config_dir, Error)
        rid = m.group(1).upper()
        body, digest, size = _read_body(m.group(2), Error)
        args = {'requestId': rid, 'body': body}
        if m.group(3):
            args['subject'] = m.group(3)
        v = _call(conf, 'project.request.reply', args, Error) or {}
        new_id = v.get('requestId', '?')
        _record(config_dir, {'kind': 'reply', 'to': rid, 'id': new_id, 'bytes': size, 'sha256': digest,
                             'principal': conf['principal'], 'sender': v.get('senderId')})
        print(f'REPLIED {new_id} to {rid} ({size} bytes, sha256 {digest})')
        _check_sender(conf, v, new_id, Error)
        return 0

    m = re.fullmatch(r'send\s+mail\s+to\s+(' + PRINCIPAL_RE + r')\s+in\s+lane\s+(' + LANE_RE + r')\s+subject\s+"([^"]{1,200})"\s+with\s+file\s+(.+)', t, re.I)
    if m:
        conf = _settings(config_dir, Error)
        to, lane, subject = m.group(1).upper(), m.group(2).lower(), m.group(3)
        body, digest, size = _read_body(m.group(4), Error)
        v = _call(conf, 'project.request.create', {'recipientId': to, 'componentId': lane, 'subject': subject,
                                                     'body': body}, Error) or {}
        new_id = v.get('requestId', '?')
        _record(config_dir, {'kind': 'send', 'to': to, 'lane': lane, 'id': new_id, 'bytes': size, 'sha256': digest,
                             'principal': conf['principal'], 'sender': v.get('senderId')})
        print(f'SENT {new_id} to {to} in lane {lane} ({size} bytes, sha256 {digest})')
        _check_sender(conf, v, new_id, Error)
        return 0

    raise Error('mail grammar: check my mailbox | show request REQ-n | mark request REQ-n read | '
                'reply to REQ-n with file /abs/file [subject "S"] | '
                'send mail to PRINCIPAL in lane LANE subject "S" with file /abs/file | mailbox whoami', 2)
