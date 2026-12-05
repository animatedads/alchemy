# sitecustomize.py - test double for oorexx_gpu_intel 0.1-dev4, tests only.
# Architecture: Tom Dyer. Code: Claude (Opus 5.5).
#
# Why Python: the thing replaced is OpenVINO's own Python API, which the
# worker drives through the ooRexx/Python bridge. Python loads this file at
# start-up when its directory is on PYTHONPATH.
#
# Active only when REXX_GPU_LIE_PRECISION is set:
#   f32, f16 or bf16  every compiled model reports that INFERENCE_PRECISION_HINT,
#                     whatever it really computes (tests PRECISION_NOT_HONOURED);
#   raise             asking a compiled model for INFERENCE_PRECISION_HINT
#                     raises, as a GPU model imported from the blob cache does on
#                     Tom's Arc GPU (0.1-dev4 live run, 4 Dec 2026).
# Nothing else is changed; the arithmetic is OpenVINO's.
import os

_lie = os.environ.get("REXX_GPU_LIE_PRECISION", "")
if _lie:
    import openvino

    _real = openvino.CompiledModel.get_property

    def _get_property(self, name):
        if name == "INFERENCE_PRECISION_HINT":
            if _lie == "raise":
                raise RuntimeError("stand-in: precision not reported, as an imported GPU model")
            return getattr(openvino.Type, _lie)
        return _real(self, name)

    openvino.CompiledModel.get_property = _get_property
