import pathlib
import struct
import sys
import unittest
sys.path.insert(0,str(pathlib.Path(__file__).resolve().parents[1]))
import grid_task_wire as g
import crexx_wire as w

class Grid(unittest.TestCase):
    def request(self):
        return dict(op='umitask.multiply',job='job-1',step=1,attempt=2,inv=99,
                    args=[7,9],args_sha256=g.digest([7,9]),deadline_ms=1000)
    def test_exchange(self):
        def exchange(frame,gen,inv,deadline):
            self.assertEqual((gen,inv,deadline),(17,99,1000))
            self.assertEqual(frame[:8],b'UMIIN001')
            return w.RESPONSE.pack(b'UMIOUT01',gen,inv,0,0,16,0,0,0,0,0)+b'CRXRES01'+struct.pack('<q',63)
        reply=g.json.loads(g.handle(g.canonical(self.request()),b'cReXx008test',17,exchange))
        self.assertEqual((reply['result'],reply['result_sha256']),(63,g.digest(63)))
    def test_rejections(self):
        for field,value in [('args_sha256','bad'),('op','unknown'),('attempt',0),('inv',True)]:
            r=self.request();r[field]=value
            with self.assertRaises(ValueError):g.parse(g.canonical(r))
        with self.assertRaises(ValueError):g.parse(b'{"op":"a","op":"b"}')
    def test_transport_failure_propagates(self):
        def lost(*args):raise TimeoutError('unknown outcome')
        with self.assertRaises(TimeoutError):
            g.handle(g.canonical(self.request()),b'cReXx008test',17,lost)

if __name__=='__main__':unittest.main()

class Stdio(unittest.TestCase):
    def test_stream(self):
        import io
        import grid_stdio
        request=Grid().request()
        source=io.BytesIO(g.canonical(request)+b'\n'+b'{}\n')
        sink=io.BytesIO()
        def lost(*args):raise TimeoutError()
        grid_stdio.serve(source,sink,b'cReXx008test',lambda:17,lost)
        replies=[g.json.loads(line) for line in sink.getvalue().splitlines()]
        self.assertEqual([r['status'] for r in replies],['unknown_outcome','rejected'])
        self.assertEqual(replies[0]['inv'],99)
    def test_line_bound(self):
        import io
        import grid_stdio
        with self.assertRaises(ValueError):
            grid_stdio.serve(io.BytesIO(b'x'*(g.MAX_LINE+1)),io.BytesIO(),b'',lambda:1,None)
