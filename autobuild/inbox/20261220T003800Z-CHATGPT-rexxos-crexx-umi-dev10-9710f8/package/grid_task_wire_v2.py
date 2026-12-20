"""Grid draft 2 JSON view of a typed cREXX operation.

The host supplies the admitted descriptor and transport. No retry, placement
or commit authority is delegated to this codec.
"""
import json
import re
import crexx_wire as wire
from grid_task_wire import canonical, digest, unique

DESCRIPTOR = "rxsig1|customerfile.compute|.string|block=.string"
MAX_LINE = 512 << 10
DECIMAL = re.compile(r'(?:0|-?[1-9][0-9]{0,255})\Z', re.ASCII)


def load_json(line):
    """Accept UTF-8 JSON only, with unique keys and no non-finite values."""
    if isinstance(line, str):
        line = line.encode('utf-8')
    if len(line) > MAX_LINE:
        raise ValueError('message too large')
    def reject_constant(value):
        raise ValueError('invalid JSON constant: ' + value)
    return json.loads(line.decode('utf-8'), object_pairs_hook=unique,
                      parse_constant=reject_constant)


def parse_request(line):
    if isinstance(line, str):
        line = line.encode('utf-8')
    if len(line) > MAX_LINE:
        raise ValueError('message too large')
    obj = load_json(line)
    fields = {'op','job','step','attempt','inv','args','args_sha256','deadline_ms'}
    if not isinstance(obj, dict) or set(obj) != fields or obj['op'] != 'customerfile.compute':
        raise ValueError('unsupported request')
    if not isinstance(obj['job'], str) or not re.fullmatch(r'[A-Za-z0-9_.-]{1,128}', obj['job']):
        raise ValueError('invalid job')
    for key in ('step','attempt','inv','deadline_ms'):
        if type(obj[key]) is not int or not 0 < obj[key] < (1 << 63):
            raise ValueError('invalid ' + key)
    args = obj['args']
    if (not isinstance(args, list) or len(args) != 1 or not isinstance(args[0], str) or
            len(args[0].encode('utf-8')) > wire.STRING_MAX or obj['args_sha256'] != digest(args)):
        raise ValueError('invalid arguments')
    return obj


def sums(value):
    if (not isinstance(value, list) or len(value) != 6 or
            any(not isinstance(v, str) or not DECIMAL.fullmatch(v) for v in value)):
        raise ValueError('expected six canonical decimal strings')
    return value


def decode_reply(line, invocation):
    if len(line) > MAX_LINE:
        raise ValueError('message too large')
    obj = load_json(line)
    if (not isinstance(obj, dict) or set(obj) != {'inv','status','code','msg','result','result_sha256'} or
            type(obj['inv']) is not int or obj['inv'] != invocation or type(obj['code']) is not int or
            not isinstance(obj['msg'], str)):
        raise ValueError('invalid response')
    if obj['status'] == 'ok':
        value = sums(obj['result'])
        if obj['code'] or obj['msg'] or obj['result_sha256'] != digest(value):
            raise ValueError('invalid result digest or status')
        return 0, value
    if obj['status'] != 'error' or obj['code'] != 1 or obj['result'] is not None or obj['result_sha256'] is not None:
        raise ValueError('invalid failure')
    return 1, None


def handle(line, program, descriptor, generation, exchange):
    """Descriptor accepts one .string and returns a .string containing the
    six-element JSON array. The actual CustomerFile binding is host supplied.
    """
    req = parse_request(line)
    if descriptor != DESCRIPTOR:
        raise ValueError('invalid CustomerFile binding')
    frame = wire.encode_request_v2(program, descriptor, req['args'], generation, req['inv'])
    reply = exchange(frame, generation, req['inv'], req['deadline_ms'])
    status, raw = wire.decode_response_v2(reply, generation, req['inv'])
    value = None
    if not status:
        if not isinstance(raw, bytes):
            raise ValueError('expected string result')
        value = sums(load_json(raw))
    return canonical(dict(inv=req['inv'], status='error' if status else 'ok',
                          code=status, msg='cREXX invocation failed' if status else '',
                          result=value, result_sha256=digest(value) if not status else None)) + b'\n'
