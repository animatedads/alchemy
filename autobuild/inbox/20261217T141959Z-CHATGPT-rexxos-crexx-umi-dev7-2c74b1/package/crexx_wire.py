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

# Version 2 preserves byte lengths, including embedded NULs.
STRING_MAX = 64 << 10
TASK2_MAX = 128 << 10
TYPES = {'.int': 1, '.string': 2}


def encode_arguments_v2(descriptor, values):
    values = tuple(values)
    if not isinstance(descriptor, str):
        raise ValueError('descriptor must be text')
    try:
        raw = descriptor.encode('ascii')
    except UnicodeEncodeError as e:
        raise ValueError('descriptor must be ASCII') from e
    parts = descriptor.split('|')
    if (not 0 < len(raw) <= MAX_DESCRIPTOR or len(parts) != 4 or
            parts[0] != 'rxsig1' or not NAME.fullmatch(parts[1]) or parts[2] not in TYPES):
        raise ValueError('unsupported descriptor')
    args = parts[3].split(',') if parts[3] else []
    if len(args) != len(values) or len(args) > MAX_ARGS:
        raise ValueError('argument count mismatch')
    chunks = [ARGS.pack(b'CRXARG02', len(raw), len(args)), raw]
    for spec, value in zip(args, values):
        match = re.fullmatch(rf'({IDENT})=(\.int|\.string)', spec)
        if not match:
            raise ValueError('unsupported argument')
        typ = TYPES[match.group(2)]
        if typ == 1:
            if type(value) is not int or not -(1 << 63) <= value < (1 << 63):
                raise ValueError('expected signed int64')
            data = struct.pack('<q', value)
        else:
            if not isinstance(value, (str, bytes)):
                raise ValueError('expected string or bytes')
            data = value.encode('utf-8') if isinstance(value, str) else value
            try:
                data.decode('utf-8', errors='strict')
            except UnicodeDecodeError as e:
                raise ValueError('expected valid UTF-8 text') from e
            if len(data) > STRING_MAX:
                raise ValueError('string too large')
        chunks.extend((struct.pack('<II', typ, len(data)), data))
    result = b''.join(chunks)
    if len(result) > TASK2_MAX:
        raise ValueError('task too large')
    return result


def encode_request_v2(program, descriptor, values, generation, invocation, deadline=0):
    program = bytes(program)
    if not 8 <= len(program) <= MAX_PROGRAM or program[:8] != b'cReXx008':
        raise ValueError('expected linked RXBIN 008')
    if not 0 < generation < (1 << 64) or not 0 < invocation < (1 << 64):
        raise ValueError('invalid generation or invocation')
    args = encode_arguments_v2(descriptor, values)
    return REQUEST.pack(b'UMIIN001', generation, invocation, deadline, len(program),
                        len(args), 0, 0) + program + args + b'\xa5'


def decode_response_v2(frame, generation, invocation):
    if len(frame) < RESPONSE.size:
        raise ValueError('short response')
    magic, gen, inv, status, rc, size, count, out, err, dropped, dropped_err = RESPONSE.unpack_from(frame)
    if (magic != b'UMIOUT01' or gen != generation or inv != invocation or
            status not in (0, 1) or rc or count or out or err or dropped or dropped_err or
            len(frame) != RESPONSE.size + size):
        raise ValueError('invalid response')
    payload = frame[RESPONSE.size:]
    if status:
        if payload:
            raise ValueError('failed response carries a value')
        return status, None
    if len(payload) < 16 or payload[:8] != b'CRXRES02':
        raise ValueError('invalid typed result')
    typ, length = struct.unpack_from('<II', payload, 8)
    if len(payload) != 16 + length:
        raise ValueError('result length mismatch')
    if typ == 1 and length == 8:
        return 0, struct.unpack_from('<q', payload, 16)[0]
    if typ == 2 and length <= STRING_MAX:
        return 0, payload[16:]
    raise ValueError('unsupported result type')

# Explicit bindings to logical bank slots. Slot values are byte strings.
SLOT_DESC = struct.Struct('<IIII')
SLOT_HEADER = struct.Struct('<8sIII')
SLOT_MAX = 64
SLOT_BYTES = 1 << 20
SLOT_NAME = re.compile(rb'[A-Za-z0-9_.-]+(?:/[A-Za-z0-9_.-]+)*\Z')
RESERVED = (b'json.cls', b'logicalwrapper.cls', b'rxregexp.cls')


def _slot_name(name):
    if not isinstance(name, str):
        raise ValueError('slot name must be text')
    raw = name.encode('ascii')
    if (not 1 <= len(raw) <= 249 or not SLOT_NAME.fullmatch(raw) or
            any(p in (b'.', b'..') for p in raw.split(b'/')) or raw in RESERVED):
        raise ValueError('invalid slot name')
    return raw


def _slots(slots):
    slots = tuple(slots)
    if len(slots) > SLOT_MAX:
        raise ValueError('too many slots')
    names, total, result = set(), 0, []
    for kind, name, cap, data in slots:
        raw = _slot_name(name)
        if (type(kind) is not int or kind not in (1, 2, 3) or type(cap) is not int or
                cap < 0 or cap > SLOT_BYTES-total or not isinstance(data, bytes) or
                (len(data) != cap if kind == 1 else not cap or bool(data)) or raw in names):
            raise ValueError('invalid slot descriptor')
        names.add(raw); total += cap
        result.append((kind, raw, cap, data))
    return result


def encode_request_slots(program, descriptor, values, slots, bindings, destination, generation, invocation, deadline=0):
    slots = _slots(slots)
    values = tuple(values)
    inner = encode_arguments_v2(descriptor, values)
    specs = descriptor.split('|')[3].split(',') if values else []
    names = {name: kind for kind, name, cap, data in slots}
    parts, seen = [], set()
    for index, name in bindings:
        raw = _slot_name(name)
        if (type(index) is not int or not 0 <= index < len(values) or index in seen or
                not specs[index].endswith('=.string') or values[index] not in (b'', '') or raw not in names):
            raise ValueError('invalid slot binding')
        seen.add(index)
        parts.append(struct.pack('<II', index, len(raw)) + raw)
    dest = _slot_name(destination) if destination is not None else b''
    if dest and names.get(dest) not in (2, 3):
        raise ValueError('invalid destination')
    args = SLOT_HEADER.pack(b'CRXSLOT1', len(inner), len(parts), len(dest)) + inner + b''.join(parts) + dest
    program = bytes(program)
    if not 8 <= len(program) <= MAX_PROGRAM or program[:8] != b'cReXx008':
        raise ValueError('expected linked RXBIN 008')
    if not 0 < generation < (1 << 64) or not 0 < invocation < (1 << 64):
        raise ValueError('invalid generation or invocation')
    descs = b''.join(SLOT_DESC.pack(k, len(n), cap, len(b)) + n + b for k,n,cap,b in slots)
    return REQUEST.pack(b'UMIIN001', generation, invocation, deadline, len(program),
                        len(args), len(slots), 0) + program + args + descs + b'\xa5'


def decode_response_slots(frame, generation, invocation, slots):
    slots = _slots(slots)
    if len(frame) < RESPONSE.size:
        raise ValueError('short response')
    magic, gen, inv, status, rc, size, count, out, err, dropped, dropped_err = RESPONSE.unpack_from(frame)
    if (magic != b'UMIOUT01' or gen != generation or inv != invocation or status not in (0, 1) or
            rc or out or err or dropped or dropped_err or size > STRING_MAX+16 or
            size > len(frame)-64 or count > SLOT_MAX or (status and (size or count))):
        raise ValueError('invalid response header')
    end = 64 + size
    clean = RESPONSE.pack(magic,gen,inv,status,rc,size,0,0,0,0,0) + frame[64:end]
    _, value = decode_response_v2(clean,generation,invocation)
    expected = [(i,cap) for i,(kind,name,cap,data) in enumerate(slots) if kind == 3] if not status else []
    if count != len(expected):
        raise ValueError('missing or extra exports')
    exports = {}
    for index, cap in expected:
        if len(frame)-end < 16:
            raise ValueError('short export')
        i, present, length, reserved = SLOT_DESC.unpack_from(frame,end); end += 16
        if i != index or present not in (0, 1) or reserved or length > cap or (not present and length) or length > len(frame)-end:
            raise ValueError('invalid export')
        exports[slots[index][1].decode('ascii')] = frame[end:end+length] if present else None
        end += length
    if end != len(frame):
        raise ValueError('trailing response bytes')
    return status, value, exports
