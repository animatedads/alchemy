"""Grid draft 2 codec for the admitted scalar cREXX fixtures."""
import hashlib
import json
import re
import crexx_wire as wire

MAX_LINE = 8192
# Program selection is host controlled. Never resolve a request as a path.
OPERATIONS = {
    'umitask.multiply': ('umitask', 'rxsig1|umitask.multiply|.int|a=.int,b=.int'),
    'umitask.twice': ('umitask', 'rxsig1|umitask.twice|.int|input=.int'),
    'umitask.add': ('umitask', 'rxsig1|umitask.add|.int|a=.int,b=.int'),
    'umitask.identity': ('umitask', 'rxsig1|umitask.identity|.int|input=.int'),
    'umitask.sumrows': ('umitask', 'rxsig1|umitask.sumrows|.int|first=.int,count=.int'),
    'crxstrings.identity': ('strings', 'rxsig1|crxstrings.identity|.string|input=.string'),
    'crxstrings.join': ('strings', 'rxsig1|crxstrings.join|.string|a=.string,b=.string'),
}


def canonical(value):
    return json.dumps(value, ensure_ascii=True, separators=(',', ':'), allow_nan=False).encode('ascii')


def digest(value):
    return hashlib.sha256(canonical(value)).hexdigest()


def unique(pairs):
    result = {}
    for key, value in pairs:
        if key in result:
            raise ValueError('duplicate JSON key')
        result[key] = value
    return result


def parse(line):
    if isinstance(line, str):
        line = line.encode('utf-8')
    if len(line) > MAX_LINE:
        raise ValueError('message too large')
    obj = json.loads(line.decode('utf-8'), object_pairs_hook=unique)
    fields = {'op', 'job', 'step', 'attempt', 'inv', 'args', 'args_sha256', 'deadline_ms'}
    if not isinstance(obj, dict) or set(obj) != fields:
        raise ValueError('unexpected fields')
    if (not isinstance(obj['op'], str) or obj['op'] not in OPERATIONS or
        not isinstance(obj['job'], str) or not re.fullmatch(r'[A-Za-z0-9_.-]{1,128}', obj['job'])):
        raise ValueError('invalid operation or job')
    for field in ('step', 'attempt', 'inv', 'deadline_ms'):
        if type(obj[field]) is not int or not 0 < obj[field] < 1 << 63:
            raise ValueError('invalid ' + field)
    args = obj['args']
    if not isinstance(args, list) or obj['args_sha256'] != digest(args):
        raise ValueError('invalid argument digest')
    _, desc = OPERATIONS[obj['op']]
    specs = desc.split('|')[3].split(',')
    if len(args) != len(specs):
        raise ValueError('argument count')
    for spec, arg in zip(specs, args):
        if spec.endswith('=.string') and not isinstance(arg, str):
            raise ValueError('expected UTF-8 text')
    # Encoding validates int64 and rejects unpaired Unicode surrogates.
    wire.encode_arguments_v2(desc, args)
    if obj['op'] == 'umitask.sumrows':
        first, count = args
        if not (1 <= first <= 1000000 and 1 <= count <= 1000):
            raise ValueError('sumrows outside admitted bounds')
    return obj


def handle(line, programs, generation, exchange):
    """Exchange receives the frame, generation, invocation and deadline budget."""
    req = parse(line)
    key, desc = OPERATIONS[req['op']]
    frame = wire.encode_request_v2(programs[key], desc, req['args'], generation, req['inv'])
    reply = exchange(frame, generation, req['inv'], req['deadline_ms'])
    status, value = wire.decode_response_v2(reply, generation, req['inv'])
    if status:
        result = None
    elif desc.split('|')[2] == '.int':
        if type(value) is not int:
            raise ValueError('unexpected result type')
        result = str(value)
    else:
        if not isinstance(value, bytes):
            raise ValueError('unexpected result type')
        result = value.decode('utf-8')
    return canonical(dict(inv=req['inv'], status='error' if status else 'ok',
                          code=status, msg='cREXX invocation failed' if status else '',
                          result=result, result_sha256=None if status else digest(result))) + b'\n'
