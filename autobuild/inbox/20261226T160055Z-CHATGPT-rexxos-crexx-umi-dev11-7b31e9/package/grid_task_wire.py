"""Draft grid stdio message codec. The caller supplies the estate transport.

No retries or process management happen here. The MI owns attempt identity,
deadlines, deduplication and commit decisions.
"""
import hashlib
import json
import re
import crexx_wire

MAX_LINE = 8192
OPERATIONS = {
    'umitask.multiply': 'rxsig1|umitask.multiply|.int|a=.int,b=.int',
    'umitask.twice': 'rxsig1|umitask.twice|.int|input=.int',
    'umitask.add': 'rxsig1|umitask.add|.int|a=.int,b=.int',
    'umitask.identity': 'rxsig1|umitask.identity|.int|input=.int',
    'umitask.sumrows': 'rxsig1|umitask.sumrows|.int|first=.int,count=.int',
}


def canonical(value):
    return json.dumps(value, ensure_ascii=True, separators=(',', ':'), allow_nan=False).encode('ascii')


def digest(value):
    return hashlib.sha256(canonical(value)).hexdigest()


def unique(pairs):
    result = {}
    for k, v in pairs:
        if k in result:
            raise ValueError('duplicate JSON key')
        result[k] = v
    return result


def parse(line):
    if isinstance(line, str):
        line = line.encode('utf-8')
    if len(line) > MAX_LINE:
        raise ValueError('message too large')
    obj = json.loads(line, object_pairs_hook=unique)
    fields = {'op','job','step','attempt','inv','args','args_sha256','deadline_ms'}
    if not isinstance(obj, dict) or set(obj) != fields:
        raise ValueError('unexpected request fields')
    if not isinstance(obj['op'], str) or obj['op'] not in OPERATIONS or not isinstance(obj['job'], str) or not re.fullmatch(
            r'[A-Za-z0-9_.-]{1,128}', obj['job']):
        raise ValueError('invalid operation or job')
    for name in ('step','attempt','inv','deadline_ms'):
        if type(obj[name]) is not int or not 0 < obj[name] < (1 << 63):
            raise ValueError('invalid ' + name)
    if not isinstance(obj['args'], list) or obj['args_sha256'] != digest(obj['args']):
        raise ValueError('invalid arguments digest')
    crexx_wire.encode_arguments(OPERATIONS[obj['op']], obj['args'])
    if obj['op'] == 'umitask.sumrows':
        first, count = obj['args']
        if not (1 <= first <= 1000000 and 1 <= count <= 1000):
            raise ValueError('sumrows outside admitted bounds')
    return obj


def handle(line, program, generation, exchange):
    """Exchange takes (bank_request, generation, invocation, deadline_ms).
    It returns the exact UMIOUT01 payload. Transport exceptions propagate to
    the MI, which decides whether an outcome is known and whether to retry.
    """
    req = parse(line)
    desc = OPERATIONS[req['op']]
    frame = crexx_wire.encode_request(program, desc, req['args'], generation, req['inv'])
    reply = exchange(frame, generation, req['inv'], req['deadline_ms'])
    status, value = crexx_wire.decode_response(reply, generation, req['inv'])
    return canonical({'inv':req['inv'], 'status':'ok' if not status else 'error',
                      'code':status, 'msg':'' if not status else 'cREXX invocation failed',
                      'result':value, 'result_sha256':digest(value) if not status else None}) + b'\n'
