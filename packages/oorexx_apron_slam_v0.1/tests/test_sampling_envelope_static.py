"""Dependency/shape checks only. NOT a substitute for ooRexx execution."""
from pathlib import Path
import unittest

ROOT = Path(__file__).resolve().parents[1]

class EnvelopeSourceStatic(unittest.TestCase):
    def test_dependency_is_existing_geometry_gate(self):
        code = (ROOT / 'src/ApronSamplingEnvelope.cls').read_text()
        self.assertIn("::requires 'ApronRoadCalibration.cls'", code)
        self.assertIn('gate=.ApronPlateSamplingGate~new', code)
        self.assertIn('scene=models[score~label]', code)
        self.assertNotIn('::class ApronPlateSamplingGate', code)

    def test_multiple_competing_models_considered(self):
        code = (ROOT / 'src/ApronSamplingEnvelope.cls').read_text()
        for marker in ('do score over allScores', 'bestCost+costDelta',
                       'if undersampled', 'if motionDominated', 'if outOfFrame',
                       'if unknownExposure', "state='GEOMETRY_SAMPLED_ONLY'"):
            self.assertIn(marker, code)

    def test_survey_is_not_single_anchor(self):
        code = (ROOT / 'src/ApronSamplingEnvelope.cls').read_text()
        self.assertIn("if a~basis<>'SURVEYED' then iterate", code)
        self.assertIn('if n<2 then return .false', code)
        self.assertIn('return maximum-minimum>=2', code)

    def test_native_tests_wired_and_have_negative_cases(self):
        run = (ROOT / 'tests/run.sh').read_text()
        self.assertIn('test_sampling_envelope.rex', run)
        self.assertIn('test_sampling_envelope_guards.rex', run)
        src = (ROOT / 'tests/test_sampling_envelope.rex').read_text()
        for marker in ('OUT_OF_FRAME_POSSIBLE', 'UNDERSAMPLED_POSSIBLE',
                       'MOTION_DOMINATED_POSSIBLE', 'EXPOSURE_UNKNOWN',
                       'CALIBRATION_UNQUALIFIED', 'GEOMETRY_SAMPLED_ONLY'):
            self.assertIn(marker, src)

    def test_no_stored_private_media_or_font(self):
        forbidden = {'.mp4', '.avi', '.mov', '.jpg', '.jpeg', '.png', '.ttf', '.woff', '.woff2', '.otf'}
        for path in ROOT.rglob('*'):
            if path.is_file():
                self.assertNotIn(path.suffix.lower(), forbidden, path.as_posix())

if __name__ == '__main__':
    unittest.main()
