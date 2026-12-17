import pathlib
import struct
import sys
import unittest
sys.path.insert(0,str(pathlib.Path(__file__).resolve().parents[1]))
import crexx_wire as w

class Slots(unittest.TestCase):
    def test_roundtrip(self):
        slots=[(1,'input',3,b'a\0b'),(3,'output',8,b''),(3,'unused',2,b'')]
        program=b'cReXx008test'
        frame=w.encode_request_slots(program,'rxsig1|x.id|.string|s=.string',
                                     [b''],slots,[(0,'input')],'output',17,99)
        self.assertEqual(w.REQUEST.unpack_from(frame)[-2:],(3,0))
        result=b'CRXRES02'+struct.pack('<II',2,3)+b'a\0b'
        exports=struct.pack('<IIII',1,1,3,0)+b'a\0b'+struct.pack('<IIII',2,0,0,0)
        response=w.RESPONSE.pack(b'UMIOUT01',17,99,0,0,len(result),2,0,0,0,0)+result+exports
        self.assertEqual(w.decode_response_slots(response,17,99,slots),
                         (0,b'a\0b',{'output':b'a\0b','unused':None}))
        for bad in (response[:-1],response+b'x',response[:-16]+struct.pack('<IIII',2,1,3,0)):
            with self.assertRaises(ValueError):w.decode_response_slots(bad,17,99,slots)

    def test_reject(self):
        desc='rxsig1|x.id|.string|s=.string'
        for slots,bindings,dest in [
            ([(1,'../x',0,b'')],[],None),
            ([(1,'a',0,b''),(2,'a',1,b'')],[],None),
            ([(1,'a',2,b'x')],[],None),
            ([(1,'a',1,b'x')],[(0,'missing')],None),
            ([(1,'a',1,b'x')],[(0,'a'),(0,'a')],None),
            ([(1,'a',1,b'x')],[],'a')]:
            with self.assertRaises(ValueError):
                w.encode_request_slots(b'cReXx008test',desc,[b''],slots,bindings,dest,17,99)

if __name__=='__main__':unittest.main()
