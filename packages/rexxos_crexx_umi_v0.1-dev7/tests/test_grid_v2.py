import io
import pathlib
import struct
import sys
import unittest
sys.path.insert(0, str(pathlib.Path(__file__).resolve().parents[1]))
import crexx_wire as wire
import grid_task_wire_v2 as grid
import grid_stdio_v2


def request(op='crxstrings.join', args=None):
    if args is None:
        args = ['café', '\0終']
    return dict(op=op, job='job-1', step=1, attempt=1, inv=9, args=args,
                args_sha256=grid.digest(args), deadline_ms=1000)


def response(gen, inv, typ, data):
    payload = b'CRXRES02' + struct.pack('<II', typ, len(data)) + data
    return wire.RESPONSE.pack(b'UMIOUT01', gen, inv, 0, 0, len(payload), 0, 0, 0, 0, 0) + payload


class GridV2(unittest.TestCase):
    def test_unicode_and_digest(self):
        req = request()
        self.assertEqual(grid.parse(grid.canonical(req)), req)
        def exchange(frame, gen, inv, deadline):
            self.assertEqual((gen, inv, deadline), (7, 9, 1000))
            self.assertIn('café'.encode(), frame)
            return response(gen, inv, 2, 'café\0終'.encode())
        out = grid.json.loads(grid.handle(grid.canonical(req),
            {'strings': b'cReXx008test'}, 7, exchange))
        self.assertEqual(out['result'], 'café\0終')
        self.assertEqual(out['result_sha256'], grid.digest(out['result']))

    def test_int64_decimal_result(self):
        req = request('umitask.identity', [-(1 << 63)])
        out = grid.json.loads(grid.handle(grid.canonical(req),
            {'umitask': b'cReXx008test'}, 7,
            lambda *args: response(7, 9, 1, struct.pack('<q', -(1 << 63)))))
        self.assertEqual(out['result'], '-9223372036854775808')
        self.assertEqual(out['result_sha256'], grid.digest(out['result']))

    def test_invalid(self):
        for args in ([True], [1 << 63], ['x']):
            with self.assertRaises(ValueError):
                grid.parse(grid.canonical(request('umitask.identity', args)))
        for args in ([b'x'], ['\ud800'], [1]):
            if isinstance(args[0], bytes):
                continue
            with self.assertRaises(ValueError):
                grid.parse(grid.canonical(request('crxstrings.identity', args)))
        bad = request()
        bad['args_sha256'] = 'bad'
        with self.assertRaises(ValueError):
            grid.parse(grid.canonical(bad))
        with self.assertRaises(ValueError):
            grid.parse(b'{"op":"a","op":"b"}')
        with self.assertRaises(ValueError):
            grid.parse(b'\xff')
        with self.assertRaises(ValueError):
            grid.parse(b'x' * (grid.MAX_LINE + 1))

    def test_wrong_result_type_and_generation(self):
        req = grid.canonical(request())
        for reply in (response(7, 9, 1, struct.pack('<q', 1)),
                      response(8, 9, 2, b'x'), response(7, 9, 2, b'\xff')):
            with self.assertRaises(ValueError):
                grid.handle(req, {'strings': b'cReXx008test'}, 7, lambda *args: reply)

    def test_stream_unknown_and_rejected(self):
        source = io.BytesIO(grid.canonical(request()) + b'\n{}\n')
        sink = io.BytesIO()
        def lost(*args):
            raise TimeoutError()
        grid_stdio_v2.serve(source, sink, {'strings': b'cReXx008test'}, lambda: 7, lost)
        replies = [grid.json.loads(x) for x in sink.getvalue().splitlines()]
        self.assertEqual([x['status'] for x in replies], ['unknown_outcome', 'rejected'])
        with self.assertRaises(ValueError):
            grid_stdio_v2.serve(io.BytesIO(b'x' * (grid.MAX_LINE + 1)), sink, {}, lambda: 7, lost)


if __name__ == '__main__':
    unittest.main()
