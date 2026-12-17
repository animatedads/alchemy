"""Frozen profile uses the same framing/tests, except unavailable SHA2."""
import unittest, json
from check import Check, parse, run, frame

class FrozenCheck(Check):
    def test_full_python_classes_imports(self):
        src='''import json, math, xml.etree.ElementTree as ET, sys
class Item:
    def __init__(self,n): self.n=n
    def total(self): return sum(i*i for i in range(self.n))
def main(arg, slots):
    root=ET.fromstring(arg)
    return json.dumps([Item(4).total(),math.isqrt(81),root.tag,root[0].text,sys.path])'''
        self.assertEqual(json.loads(parse(run(frame(src,b'<root><child>text</child></root>')))[1]),[14,9,'root','text',[]])
    def test_xml_slot_roundtrip(self):
        slots=[(1,b'input/xml',43,b'<a xmlns="urn:umi"><b x="1">hello</b></a>'),(3,b'output/json',256,b'')]
        slots[0]=(1,slots[0][1],len(slots[0][3]),slots[0][3])
        src='''import xml.etree.ElementTree as ET, json
import pyexpat, _elementtree, sys
def main(arg,s):
    assert pyexpat.__spec__.origin == 'built-in'
    assert _elementtree.__spec__.origin == 'built-in'
    assert ET.__spec__.origin == 'frozen'
    a=ET.fromstring(s.read('input/xml'))
    b=a.find('{urn:umi}b')
    s.write('output/json',json.dumps({'tag':b.tag,'attribute':b.get('x'),'text':b.text}).encode())
    return ET.tostring(a, encoding='utf-8')'''
        r=parse(run(frame(src,slots=slots)),slots=slots)
        self.assertEqual(r[0],0,r[3]);self.assertEqual(json.loads(r[-1][0][2]),{'tag':'{urn:umi}b','attribute':'1','text':'hello'})
        self.assertIn(b'hello',r[1])
    def test_xml_invalid_rollback(self):
        slots=[(3,b'out',10,b'')]
        src='''import xml.etree.ElementTree as ET
def main(arg,s):
    s.write('out',b'pending')
    ET.fromstring(arg)'''
        r=parse(run(frame(src,b'<a>',slots)),slots=slots)
        self.assertEqual((r[0],r[1],r[-1]),(1,b'',[]));self.assertIn(b'ParseError',r[3])
    def test_frozen_inventory(self):
        src='''import sys, json, encodings, traceback, re
import xml.etree.ElementTree as ET
def main(arg,s):
    assert sys.path == []
    assert all(m.__spec__.origin == 'frozen' for m in (json,encodings,traceback,re,ET))
    for name in ('_socket','_sha2','_hashlib','pathlib'):
        try: __import__(name)
        except ModuleNotFoundError: pass
        else: raise AssertionError(name)
    return b'ROM' '''
        r=parse(run(frame(src)));self.assertEqual((r[0],r[1]),(0,b'ROM'),r[3])
    def test_encoding(self):
        src='''import xml.etree.ElementTree as ET
def main(arg,s):
    return ET.fromstring(arg).text'''
        r=parse(run(frame(src,'<?xml version="1.0" encoding="utf-16"?><a>£ café</a>'.encode('utf-16'))));self.assertEqual(r[1],'£ café'.encode())

# Load only derived suite, not its hosted base again.
if __name__=='__main__':
    r=unittest.TextTestRunner(verbosity=2).run(unittest.defaultTestLoader.loadTestsFromTestCase(FrozenCheck));raise SystemExit(not r.wasSuccessful())
