"""cREXX µMI framing helpers for integration into the existing estate host.
These functions have no process, placement, bank mapping or recovery authority.
"""
import re
import struct

REQUEST = struct.Struct('<8sQQqIIII')
RESPONSE = struct.Struct('<8sQQiiIIIIQQ')
ARGS = struct.Struct('<8sII')
MAX_PROGRAM = 256 << 10
MAX_DESCRIPTOR = 256
MAX_ARGS = 16
IDENT = r'[A-Za-z_][A-Za-z_0-9]*'
NAME = re.compile(rf'{IDENT}(?:\.{IDENT})+\Z')
ARG = re.compile(rf'{IDENT}=\.int\Z')


def _descriptor(value, count):
    if not isinstance(value, str):
        raise ValueError('descriptor must be text')
    try:
        raw = value.encode('ascii')
    except UnicodeEncodeError as e:
        raise ValueError('descriptor must be ASCII') from e
    parts = value.split('|')
    if (not 0 < len(raw) <= MAX_DESCRIPTOR or len(parts) != 4 or
            parts[0] != 'rxsig1' or not NAME.fullmatch(parts[1]) or parts[2] != '.int'):
        raise ValueError('unsupported descriptor')
    args = parts[3].split(',') if parts[3] else []
    if len(args) != count or count > MAX_ARGS or not all(ARG.fullmatch(a) for a in args):
        raise ValueError('unsupported arguments')
    return raw


def encode_arguments(descriptor, values):
    values = tuple(values)
    raw = _descriptor(descriptor, len(values))
    if any(type(v) is not int or not -(1 << 63) <= v < (1 << 63) for v in values):
        raise ValueError('argument outside signed int64')
    return ARGS.pack(b'CRXARG01', len(raw), len(values)) + raw + b''.join(
        struct.pack('<q', v) for v in values)


def encode_request(program, descriptor, values, generation, invocation, deadline=0):
    program = bytes(program)
    if not 8 <= len(program) <= MAX_PROGRAM or program[:8] != b'cReXx008':
        raise ValueError('expected linked RXBIN 008')
    if not 0 < generation < (1 << 64) or not 0 < invocation < (1 << 64):
        raise ValueError('invalid generation or invocation')
    args = encode_arguments(descriptor, values)
    return REQUEST.pack(b'UMIIN001', generation, invocation, deadline, len(program),
                        len(args), 0, 0) + program + args + b'\xa5'


def decode_response(frame, generation, invocation):
    """Return (status, value). A failed invocation has value None."""
    if len(frame) < RESPONSE.size:
        raise ValueError('short response')
    magic, gen, inv, status, rc, size, count, out, err, dropped, dropped_err = RESPONSE.unpack_from(frame)
    if (magic != b'UMIOUT01' or gen != generation or inv != invocation or
            status not in (0, 1) or rc or count or out or err or dropped or dropped_err):
        raise ValueError('unexpected response header')
    if len(frame) != RESPONSE.size + size:
        raise ValueError('response length mismatch')
    if status:
        if size:
            raise ValueError('failed response carries a value')
        return status, None
    if size != 16 or frame[64:72] != b'CRXRES01':
        raise ValueError('unexpected typed result')
    return status, struct.unpack_from('<q', frame, 72)[0]
