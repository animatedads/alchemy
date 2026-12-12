"""Static acceptance: source-only Apron SLAM and Autobuilder wiring."""
import json
import pathlib
import unittest

ROOT = pathlib.Path(__file__).resolve().parents[1]

class Dev6Static(unittest.TestCase):
    def test_slot_projection_is_in_world_before_image(self):
        s = (ROOT / 'src/ApronPlateExposure.cls').read_text()
        self.assertIn('pointOnPlate(scene~camera,corners', s)
        self.assertIn('camera~project(p)', s)
        self.assertIn("::requires 'ApronRoadGeometry.cls'", s)

    def test_shutter_across_multiple_times(self):
        s = (ROOT / 'src/ApronPlateExposure.cls').read_text()
        self.assertIn('phase=(sample-1)/(subsamples-1)', s)
        self.assertIn('maximumMotionSquared', s)
        self.assertIn("state='FACE_AWAY'", s)

    def test_native_suite_includes_new_tests(self):
        runner = (ROOT/'tests/run.sh').read_text()
        for t in ('test_plate_exposure.rex','test_plate_exposure_guards.rex'):
            self.assertIn(t, runner)

    def test_maths_is_real_autobuilder_dependency(self):
        m=json.loads((ROOT/'integration.json').read_text())
        self.assertEqual('alchemy.autobuild.integration/0.3',m['schema'])
        paths=m['environment']['rexx_path']['entries']
        self.assertIn('${REPO_ROOT}/packages/oorexx_maths_v0.21/rexx',paths)
        argv=[t['argv'] for t in m['tests']]
        self.assertIn(['rexx','tests/test_canonical_maths.rex'],argv)
        self.assertIn("::requires 'MathsBootstrap.cls'",(ROOT/'tests/test_canonical_maths.rex').read_text())

    def test_no_private_assets(self):
        banned={'.mp4','.mov','.mkv','.ttf','.woff','.png','.jpg','.jpeg','.heic'}
        for p in ROOT.rglob('*'):
            if p.is_file():
                self.assertNotIn(p.suffix.lower(), banned, str(p))

if __name__=='__main__': unittest.main()
