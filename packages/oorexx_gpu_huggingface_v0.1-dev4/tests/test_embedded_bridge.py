"""Test-only fake CUDA library and ZeroGPU decorator.

The actual upstream bridge and actual Rexx Space routine execute inside this
test host. A fake device is never claimed as qualification.
"""
import importlib.util
import pathlib
import sys
import types

trace = []
spaces = types.ModuleType("spaces")
def decorate(**kw):
    def bind(fn):
        fn.scheduler = kw
        return fn
    return bind
spaces.GPU = decorate
sys.modules["spaces"] = spaces
from fake_cuda_library import torch, trace

path = pathlib.Path(__file__).resolve().parents[1]/"space"/"host_binding.py"
spec = importlib.util.spec_from_file_location("host_binding", path)
host = importlib.util.module_from_spec(spec)
spec.loader.exec_module(host)
request = dict(schema="rexx-gpu.matrix/2", id="HF-TST",
               operation="matrix.matmul@1", precision="EXACT", model="ANY_GPU",
               min_vram_bytes=0, max_gpu_seconds=20, dtype="FLOAT32",
               a_shape=[2, 2], a_values=['1','2','3','4'], a_hex='0000803F000000400000404000008040',
               b_shape=[2, 2], b_values=['5','6','7','8'], b_hex='0000A0400000C0400000E04000000041')
job = dict(job_id="HF-TST", operation_id="REXX_GPU_MATRIX_MATMUL_V2",
           tier="ZEROGPU_LARGE", expected_gpu_seconds=20)
out = host.rexx_gpu_large(request, job)
assert out["status"] == "COMPLETED", out
assert out["values"] == [19, 22, 43, 50], out
assert out["bytes_hex"] == "000098410000B04100002C4200004842", out
assert out["device_type"] == "cuda" and out["gpu_seconds"] == 0.0002, out
assert trace == ["record", "matmul", "record", "sync"], trace
assert host.rexx_gpu_large.scheduler["duration"](request, job) == 20
print("PASS: real embedded Rexx round trip, mock CUDA and event sequence")
trace.clear()
torch.cuda.is_available = lambda: False
out = host.rexx_gpu_large(request, job)
assert out["status"] == "FAILED" and not trace, out
print("PASS: CPU-only refusal before any matmul")
torch.cuda.is_available = lambda: True
bad = dict(job, job_id="DIFFERENT")
out = host.rexx_gpu_large(request, bad)
assert out["status"] == "FAILED" and not trace, out
print("PASS: request identity mismatch fails closed")
bad = dict(job, expected_gpu_seconds=21)
out = host.rexx_gpu_large(request, bad)
assert out["status"] == "FAILED" and not trace, out
print("PASS: budget mismatch fails closed")
print("PASS 4 embedded upstream bridge tests; mocked CUDA, no device usage.")
