#!/usr/bin/env python3
"""Synthetic protocol checks only, not emulator observations."""
import json, unittest
from qualify_results import ROOT,qualify,read_jsonl
class ContractTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.row=next(r for r in read_jsonl(ROOT/'evidence/matrix.jsonl') if r['image_status']=='READY' and r['native_status']=='AGREE' and r['expected']<0)
        c=json.loads((ROOT/cls.row['image']).with_name('contract.json').read_text())
        cls.obs=dict(case=cls.row['case'],optimization=cls.row['optimization'],image_sha256=cls.row['image_sha256'],machine_revision='SYNTHETIC-TEST-NOT-EXECUTION',steps=1,outcome='STOP',pc=c['stop_before'],result_hex=cls.row['expected'].to_bytes(4,'little',signed=True).hex(),stdout_hex=cls.row['native_stdout_hex'])
    def verdict(self,**changes): return qualify([self.row],[dict(self.obs,**changes)])[0]['verdict']
    def test_pending(self): self.assertEqual(qualify([self.row],[])[0]['verdict'],'PENDING')
    def test_signed(self): self.assertEqual(self.verdict(),'THREE_WAY_AGREE')
    def test_bad_value(self): self.assertEqual(self.verdict(result_hex='00000000'),'MACHINE_DIFFERS')
    def test_bad_pc(self): self.assertEqual(self.verdict(pc=0),'WRONG_STOP_PC')
    def test_bad_output(self): self.assertEqual(self.verdict(stdout_hex='aa'),'MACHINE_DIFFERS')
    def test_limit(self): self.assertEqual(self.verdict(outcome='LIMIT'),'MACHINE_LIMIT')
    def test_wrong_hash(self):
        with self.assertRaises(ValueError): self.verdict(image_sha256='0'*64)
    def test_duplicate(self):
        with self.assertRaises(ValueError): qualify([self.row],[self.obs,self.obs])
    def test_missing_revision(self):
        with self.assertRaises(ValueError): self.verdict(machine_revision='')
    def test_short_result(self):
        with self.assertRaises(ValueError): self.verdict(result_hex='ab')
if __name__=='__main__': unittest.main(verbosity=2)
