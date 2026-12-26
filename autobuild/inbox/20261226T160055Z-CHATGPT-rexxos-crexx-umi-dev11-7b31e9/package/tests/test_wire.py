import pathlib
import struct
import sys
import unittest
sys.path.insert(0, str(pathlib.Path(__file__).resolve().parents[1]))
import crexx_wire as w

class Wire(unittest.TestCase):
    def test_request(self):
        program=b'cReXx008data'
        frame=w.encode_request(program,'rxsig1|umitask.twice|.int|input=.int',[-42],17,99)
        self.assertEqual(w.REQUEST.unpack_from(frame)[:3],(b'UMIIN001',17,99))
        self.assertEqual(frame[-1],0xa5)
        self.assertIn(b'CRXARG01',frame)
        self.assertEqual(struct.unpack_from('<q',frame,len(frame)-9)[0],-42)
    def test_reject(self):
        for desc,vals in [('rxsig1|x|.int|a=.int',[1]),
                          ('rxsig1|a.b|.int|a=.string',[1]),
                          ('rxsig1|a.b|.int|a=.int',[1<<63]),
                          ('rxsig1|a.b|.int|a=.int',[])]:
            with self.assertRaises(ValueError):w.encode_arguments(desc,vals)
        with self.assertRaises(ValueError):w.encode_request(b'bad','',[],1,1)
    def test_response(self):
        header=w.RESPONSE.pack(b'UMIOUT01',17,99,0,0,16,0,0,0,0,0)
        frame=header+b'CRXRES01'+struct.pack('<q',-2**63)
        self.assertEqual(w.decode_response(frame,17,99),(0,-2**63))
        for bad in (frame[:-1],frame+b'x',b'X'+frame[1:]):
            with self.assertRaises(ValueError):w.decode_response(bad,17,99)
        with self.assertRaises(ValueError):w.decode_response(frame,18,99)
        failed=w.RESPONSE.pack(b'UMIOUT01',17,99,1,0,0,0,0,0,0,0)
        self.assertEqual(w.decode_response(failed,17,99),(1,None))

if __name__=='__main__':unittest.main()
