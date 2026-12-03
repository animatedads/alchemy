"""Stand-in for Google's side of Colab, used only by tests/test_live_standin.rex.

Architecture: Tom Dyer. Code: Claude (Opus 5.5). oorexx_gpu_colab 0.1-dev3.

Why this is Python: the two things it replaces are Python - google-colab-cli's
network client (the calls to Google) and the Colab VM's Jupyter kernel.
Everything above them runs for real: colab_cli's own new / stop / get_session
and session store, Josep Maria Blasco's bridge, ColabUpstreamTransport,
ColabKernel, ColabMatrixOperation, colab_worker.rex, colab_control.rex and
ColabGpuProvider.

It does nothing unless REXX_GPU_COLAB_STANDIN names a directory. The test puts
this directory on PYTHONPATH and points HOME at a scratch directory, so the
real ~/.config/colab-cli is never read or written and Google is never called.

The stand-in "GPU" is plain Python arithmetic on the CPU (no torch, no numpy).
Its device name says so, so its results can never be mistaken for a GPU run.

Files in $REXX_GPU_COLAB_STANDIN (shared by the worker and control processes):
  behaviour        normal | refuse | stuck | nocuda   (default normal)
  assignments.json endpoint -> accelerator, the "account's" live assignments
  events.log       ASSIGN / UNASSIGN / UNASSIGN-IGNORED lines
"""
import os

_DIR = os.environ.get("REXX_GPU_COLAB_STANDIN")

if _DIR:
    import builtins as _builtins
    import contextlib as _contextlib
    import fcntl as _fcntl
    import io as _io
    import json as _json
    import time as _time
    import traceback as _traceback
    import types as _types
    import uuid as _uuid

    import colab_cli.client as _client_mod
    import colab_cli.common as _common
    import colab_cli.commands.session as _session_cmd
    import colab_cli.runtime as _runtime_mod

    DEVICE_NAME = "STANDIN T4 (CPU test double, not a GPU)"

    def _behaviour():
        try:
            with open(os.path.join(_DIR, "behaviour")) as f:
                return f.read().strip() or "normal"
        except OSError:
            return "normal"

    def _event(text):
        with open(os.path.join(_DIR, "events.log"), "a") as f:
            f.write(text + "\n")

    @_contextlib.contextmanager
    def _assignments():
        """The account's assignments, locked across processes."""
        path = os.path.join(_DIR, "assignments.json")
        with open(path, "a+") as f:
            _fcntl.flock(f, _fcntl.LOCK_EX)
            f.seek(0)
            text = f.read()
            data = _json.loads(text) if text.strip() else {}
            yield data
            f.seek(0)
            f.truncate()
            f.write(_json.dumps(data))

    def _proxy(endpoint):
        return _client_mod.RuntimeProxyInfo.model_validate(
            {"token": "standin-token", "tokenExpiresInSeconds": 3600,
             "url": "https://standin.invalid/" + endpoint})

    class StandInClient:
        """Replaces colab_cli.client.Client: no network, no credentials."""

        def assign(self, notebook_hash, variant=None, accelerator=None, shape=None):
            if _behaviour() == "refuse":
                raise _client_mod.TooManyAssignmentsError("stand-in: refused")
            endpoint = "standin-" + _uuid.uuid4().hex[:12]
            with _assignments() as a:
                a[endpoint] = getattr(accelerator, "value", str(accelerator))
            _event("ASSIGN " + endpoint)
            return _client_mod.Assignment.model_validate(
                {"endpoint": endpoint,
                 "runtimeProxyInfo": _proxy(endpoint).model_dump(by_alias=True)})

        def list_assignments(self):
            with _assignments() as a:
                items = dict(a)
            return [_types.SimpleNamespace(endpoint=e, accelerator=acc,
                                           runtime_proxy_info=_proxy(e))
                    for e, acc in items.items()]

        def unassign(self, endpoint):
            if _behaviour() == "stuck":
                _event("UNASSIGN-IGNORED " + endpoint)
                return
            with _assignments() as a:
                a.pop(endpoint, None)
            _event("UNASSIGN " + endpoint)

        def get_consumption_user_info(self):
            with _assignments() as a:
                n = len(a)
            return _types.SimpleNamespace(paid_compute_units_balance=98.5,
                                          consumption_rate_hourly=1.76 * n,
                                          assignments_count=n)

    # ---- the VM: a Jupyter-like kernel whose "cuda" is the CPU ----------
    # A minimal FLOAT32 tensor in plain Python (struct), so the test needs
    # neither torch nor numpy: only the calls ColabMatrixOperation makes exist.

    import struct as _struct

    def _f32(x):
        return _struct.unpack("<f", _struct.pack("<f", x))[0]

    class _DType:
        def __init__(self, name):
            self.name = name

        def __str__(self):
            return "torch." + self.name

    _FLOAT32 = _DType("float32")
    _precision = ["highest"]

    class _Tensor:
        """FLOAT32 values, a shape, and whether it is 'on the device'."""

        def __init__(self, values, shape, on_device):
            self.values = list(values)
            self.shape = tuple(shape)
            self.is_cuda = on_device
            self.dtype = _FLOAT32

        def reshape(self, *shape):
            if len(shape) == 1 and isinstance(shape[0], (list, tuple)):
                shape = tuple(shape[0])
            n = 1
            for d in shape:
                n *= d
            if n != len(self.values):
                raise RuntimeError("shape %r is invalid for input of size %d" % (shape, len(self.values)))
            return _Tensor(self.values, shape, self.is_cuda)

        def to(self, *args, device=None, **kw):
            return _Tensor(self.values, self.shape, "cuda" in str(device))

        def flatten(self):
            return _Tensor(self.values, (len(self.values),), self.is_cuda)

        def cpu(self):
            return _Tensor(self.values, self.shape, False)

        def tolist(self):
            if len(self.shape) != 1:
                raise RuntimeError("stand-in tolist: 1-D only")
            return list(self.values)

        def numpy(self):
            if self.is_cuda:
                raise TypeError("can't convert cuda:0 device type tensor to numpy")
            return self

        def tobytes(self):
            return _struct.pack("<%df" % len(self.values), *self.values)

    def _frombuffer(buf, dtype=None):
        if dtype is not _FLOAT32:
            raise TypeError("stand-in frombuffer: float32 only")
        data = bytes(buf)
        return _Tensor(_struct.unpack("<%df" % (len(data) // 4), data), (len(data) // 4,), False)

    def _matmul(a, b):
        if not (a.is_cuda and b.is_cuda):
            raise RuntimeError("Expected all tensors to be on the same device")
        (m, k), (k2, n) = a.shape, b.shape
        if k != k2:
            raise RuntimeError("mat1 and mat2 shapes cannot be multiplied")
        out = []
        for i in range(m):
            for j in range(n):
                acc = 0.0
                for p in range(k):  # single-precision multiply-add, as on the GPU
                    acc = _f32(acc + _f32(a.values[i * k + p] * b.values[p * n + j]))
                out.append(acc)
        return _Tensor(out, (m, n), True)

    class _Event:
        def __init__(self, enable_timing=False):
            self.at = None

        def record(self):
            self.at = _time.perf_counter()

        def synchronize(self):
            pass

        def elapsed_time(self, other):
            return max((other.at - self.at) * 1000.0, 0.001)

    def _vm_torch():
        cuda = _types.SimpleNamespace(
            is_available=lambda: _behaviour() != "nocuda",
            get_device_name=lambda index=0: DEVICE_NAME,
            get_device_properties=lambda index=0: _types.SimpleNamespace(total_memory=15828320256),
            Event=_Event)
        return _types.SimpleNamespace(
            cuda=cuda,
            float32=_FLOAT32,
            frombuffer=_frombuffer,
            matmul=_matmul,
            set_float32_matmul_precision=lambda p: _precision.__setitem__(0, p),
            get_float32_matmul_precision=lambda: _precision[0])

    def _vm_builtins():
        b = dict(vars(_builtins))
        real_import = _builtins.__import__

        def vm_import(name, *args, **kw):
            if name == "torch":
                return _vm_torch()
            return real_import(name, *args, **kw)

        b["__import__"] = vm_import
        return b

    class StandInRuntime:
        """Replaces colab_cli.runtime.ColabRuntime. One namespace per session URL,
        like one kernel per session; outputs in Jupyter's shape."""

        kernels = {}

        def __init__(self, url, token, session_name=None, history=None,
                     kernel_id=None, session_id=None, **kw):
            self.namespace = StandInRuntime.kernels.setdefault(
                url, {"__builtins__": _vm_builtins()})

        def execute_code(self, code, allow_stdin=False, stdin_hook=None,
                         output_hook=None, timeout=None):
            out = _io.StringIO()
            items = []
            try:
                with _contextlib.redirect_stdout(out):
                    exec(compile(code, "<standin-cell>", "exec"), self.namespace)
            except Exception as e:  # reported exactly as a Jupyter error output
                if out.getvalue():
                    items.append({"output_type": "stream", "name": "stdout", "text": out.getvalue()})
                items.append({"output_type": "error", "ename": type(e).__name__,
                              "evalue": str(e),
                              "traceback": _traceback.format_exc().splitlines()})
                return items
            if out.getvalue():
                items.append({"output_type": "stream", "name": "stdout", "text": out.getvalue()})
            return items

        def stop(self, shutdown_kernel=False):
            pass

    _common.state._client = StandInClient()
    _runtime_mod.ColabRuntime = StandInRuntime
    _session_cmd.ColabRuntime = StandInRuntime
