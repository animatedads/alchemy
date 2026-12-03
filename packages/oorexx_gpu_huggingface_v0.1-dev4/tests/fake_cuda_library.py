"""TEST FIXTURE ONLY; no actual GPU. Never install on a Space."""
import struct
import sys
import types
trace = []
torch = types.ModuleType("torch")
class Dtype:
    def __init__(self, label):
        self.label = label
    def __str__(self):
        return self.label
torch.float32, torch.float64 = Dtype("torch.float32"), Dtype("torch.float64")
torch.precision = "unset"
def set_precision(p):
    torch.precision = p
torch.set_float32_matmul_precision = set_precision
torch.get_float32_matmul_precision = lambda: torch.precision
class Tensor:
    def __init__(self, items, *, dtype, device):
        self.values, self.dtype = list(items), dtype
        self.device = types.SimpleNamespace(type=device)
        self.shape = (len(items),)
    def reshape(self, *shape):
        self.shape = shape
        return self
    def cpu(self):
        self.device = types.SimpleNamespace(type="cpu")
        return self
    def to(self, device):
        self.device = types.SimpleNamespace(type=device)
        return self
    def contiguous(self):
        return self
    def numpy(self):
        return types.SimpleNamespace(tobytes=lambda: struct.pack("<%sf"%len(self.values), *self.values))
    def flatten(self):
        return self
    def tolist(self):
        return self.values
def matmul(a, b):
    assert a.device.type == b.device.type == "cuda"
    assert torch.precision == "highest"
    trace.append("matmul")
    m, k = a.shape
    _, n = b.shape
    values = [sum(a.values[i*k+l]*b.values[l*n+j] for l in range(k))
              for i in range(m) for j in range(n)]
    return Tensor(values, dtype=a.dtype, device="cuda").reshape(m, n)
torch.tensor, torch.matmul = Tensor, matmul
torch.frombuffer = lambda buf, dtype: Tensor(struct.unpack("<%sf"%(len(buf)//4), buf), dtype=dtype, device="cpu")
class Event:
    def __init__(self, *, enable_timing):
        assert enable_timing is True
    def record(self):
        trace.append("record")
    def synchronize(self):
        trace.append("sync")
    def elapsed_time(self, end):
        return 0.2
torch.cuda = types.SimpleNamespace(
    is_available=lambda: True,
    get_device_properties=lambda index: types.SimpleNamespace(
        name="NVIDIA RTX PRO 6000 Blackwell (FIXTURE - NOT HARDWARE)", total_memory=50000000000),
    Event=Event)
sys.modules["torch"] = torch

