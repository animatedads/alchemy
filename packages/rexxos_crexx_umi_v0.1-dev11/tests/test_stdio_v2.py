import io
import json
import pathlib
import struct
import sys
import unittest
sys.path.insert(0,str(pathlib.Path(__file__).resolve().parents[1]))
import grid_stdio_v2 as stdio
import crexx_wire as wire
from grid_task_wire import canonical, digest

class Stdio(unittest.TestCase):
    def request(self, inv):
        args=['A,"B",$1.00']
        return canonical(dict(op='customerfile.compute',job='test',step=1,
            attempt=1,inv=inv,args=args,args_sha256=digest(args),deadline_ms=500))+b'\n'
    def test_rejection_and_transport_loss(self):
        calls=[]
        def exchange(frame,gen,inv,deadline):
            calls.append(inv)
            if inv==2:raise OSError('lost')
            raw=canonical(['1','1','100','100','1','10000'])
            payload=b'CRXRES02'+struct.pack('<II',2,len(raw))+raw
            return wire.RESPONSE.pack(b'UMIOUT01',gen,inv,0,0,len(payload),0,0,0,0,0)+payload
        sink=io.BytesIO()
        stdio.serve(io.BytesIO(b'{}\n'+self.request(1)+self.request(2)),sink,
            b'cReXx008test','rxsig1|customerfile.compute|.string|block=.string',
            lambda:17,exchange)
        replies=[json.loads(x) for x in sink.getvalue().splitlines()]
        self.assertEqual([r['status'] for r in replies],['rejected','ok','unknown_outcome'])
        self.assertEqual(calls,[1,2])
    def test_invalid_customer_block_never_dispatches(self):
        args=['A,"B",$1.2x']
        line=canonical(dict(op='customerfile.compute',job='test',step=1,
            attempt=1,inv=1,args=args,args_sha256=digest(args),deadline_ms=500))+b'\n'
        def forbidden(*args):
            self.fail('invalid block dispatched')
        sink=io.BytesIO()
        stdio.serve(io.BytesIO(line),sink,b'cReXx008test',
            'rxsig1|customerfile.compute|.string|block=.string',forbidden,forbidden)
        self.assertEqual(json.loads(sink.getvalue())['status'],'rejected')

    def test_unterminated(self):
        with self.assertRaises(ValueError):
            stdio.serve(io.BytesIO(b'{}'),io.BytesIO(),None,None,None,None)
if __name__=='__main__':unittest.main()
