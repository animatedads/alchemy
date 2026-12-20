import pathlib
import struct
import sys
import unittest
sys.path.insert(0,str(pathlib.Path(__file__).resolve().parents[1]))
import grid_task_wire_v2 as g
import crexx_wire as w
from grid_task_wire import canonical, digest

class GridV2(unittest.TestCase):
    def request(self):
        args=['rows café\0']
        return dict(op='customerfile.compute',job='job',step=1,attempt=2,inv=99,
                    args=args,args_sha256=digest(args),deadline_ms=500)
    def test_large_sums(self):
        values=['1','-2','9007199254740993','0','999999999999999999999','42']
        def exchange(frame,gen,inv,deadline):
            self.assertEqual((gen,inv,deadline),(17,99,500))
            raw=canonical(values)
            payload=b'CRXRES02'+struct.pack('<II',2,len(raw))+raw
            return w.RESPONSE.pack(b'UMIOUT01',gen,inv,0,0,len(payload),0,0,0,0,0)+payload
        reply=g.handle(canonical(self.request()),b'cReXx008test',
                       g.DESCRIPTOR,17,exchange)
        self.assertEqual(g.decode_reply(reply,99),(0,values))
        with self.assertRaises(ValueError):g.decode_reply(reply,100)
    def test_reject(self):
        for bad in ('-0','01','+1','1e3','1.0',1,True):
            with self.assertRaises(ValueError):g.sums(['0']*5+[bad])
        r=self.request();r['args_sha256']='bad'
        with self.assertRaises(ValueError):g.parse_request(canonical(r))
        r=self.request();r['args']=['x'*65537];r['args_sha256']=digest(r['args'])
        with self.assertRaises(ValueError):g.parse_request(canonical(r))
    def test_strict_utf8_and_binding(self):
        request = canonical(self.request()).decode('ascii')
        for encoded in (request.encode('utf-16'), request.encode('utf-32'), b'\xff'):
            with self.assertRaises(ValueError):
                g.parse_request(encoded)
        with self.assertRaises(ValueError):
            g.decode_reply('{"inv":99}'.encode('utf-16'), 99)
        def forbidden(*args):
            self.fail('unexpected dispatch')
        with self.assertRaises(ValueError):
            g.handle(canonical(self.request()), b'cReXx008test',
                     'rxsig1|test.identity|.string|input=.string', 17, forbidden)
        with self.assertRaises(ValueError):
            g.load_json(b'{"x":NaN}')
        with self.assertRaises(ValueError):
            g.load_json(b'{"x":1,"x":2}')

    def test_failure(self):
        reply=canonical(dict(inv=99,status='error',code=1,msg='failed',result=None,result_sha256=None))
        self.assertEqual(g.decode_reply(reply,99),(1,None))

if __name__=='__main__':unittest.main()
