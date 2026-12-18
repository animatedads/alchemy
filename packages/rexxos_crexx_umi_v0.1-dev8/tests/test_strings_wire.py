import pathlib, struct, sys, unittest
sys.path.insert(0,str(pathlib.Path(__file__).resolve().parents[1]))
import crexx_wire as w

class StringWire(unittest.TestCase):
    desc='rxsig1|crxstrings.identity|.string|input=.string'
    def test_lengths(self):
        for value in (b'',b'a\0b','café',b'x'*w.STRING_MAX):
            encoded=w.encode_arguments_v2(self.desc,[value])
            raw=value.encode() if isinstance(value,str) else value
            pos=16+len(self.desc)
            self.assertEqual(struct.unpack_from('<II',encoded,pos),(2,len(raw)))
            self.assertEqual(encoded[pos+8:],raw)
    def test_bounds(self):
        for value in (b'x'*(w.STRING_MAX+1),b'\xff',b'\xc0\x80',42,None):
            with self.assertRaises(ValueError):w.encode_arguments_v2(self.desc,[value])
        with self.assertRaises(ValueError):w.encode_arguments_v2(self.desc,[])
    def test_response(self):
        value=b'a\0b'
        payload=b'CRXRES02'+struct.pack('<II',2,len(value))+value
        header=w.RESPONSE.pack(b'UMIOUT01',1,2,0,0,len(payload),0,0,0,0,0)
        self.assertEqual(w.decode_response_v2(header+payload,1,2),(0,value))
        for bad in (header+payload[:-1],header+payload+b'x'):
            with self.assertRaises(ValueError):w.decode_response_v2(bad,1,2)
    def test_mixed(self):
        data=w.encode_arguments_v2('rxsig1|test.mix|.int|n=.int,s=.string',[42,b'abc'])
        self.assertTrue(data.endswith(struct.pack('<IIqII',1,8,42,2,3)+b'abc'))

if __name__=='__main__':unittest.main()
