# sitecustomize.py - test double for oorexx_gpu_intel 0.1-dev4, tests only.
# Architecture: Tom Dyer. Code: Claude (Opus 5.5).
#
# Why Python: the thing replaced is OpenVINO's own Python API, which the
# worker drives through the ooRexx/Python bridge. Python loads this file at
# start-up when its directory is on PYTHONPATH.
#
# Active only when REXX_GPU_LIE_PRECISION is set (f32, f16 or bf16): every
# compiled model then reports that INFERENCE_PRECISION_HINT, whatever it
# really computes. That reproduces what Tom's Arc GPU did on 4 Dec 2026 with
# a stale shared cache, so the worker's PRECISION_NOT_HONOURED check can be
# tested on a CPU. Nothing else is changed; the arithmetic is OpenVINO's.
import os

_lie = os.environ.get("REXX_GPU_LIE_PRECISION", "")
if _lie:
    import openvino

    _real = openvino.CompiledModel.get_property

    def _get_property(self, name):
        if name == "INFERENCE_PRECISION_HINT":
            return getattr(openvino.Type, _lie)
        return _real(self, name)

    openvino.CompiledModel.get_property = _get_property
