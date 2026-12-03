"""Space SDK binding only; the Workload and validation are in ooRexx.
Import attach() in the estate's existing authorised Gradio application.
Nothing in this module starts a Python process or runs caller-supplied code.
"""
from pathlib import Path
import json
import spaces

_ROUTINE = Path(__file__).with_name("dispatch.rex").read_text(encoding="utf-8")

def _duration(request, _job):
    # Platform envelope only. Rexx validates the workload & bound identity.
    value = _job["expected_gpu_seconds"]
    if type(value) is not int or not 1 <= value <= 120:
        raise ValueError("Invalid GPU duration")
    return value

def _dispatch(request, _job, tier):
    import oorexx
    # No interpreter or CUDA state is created in the parent before allocation.
    with oorexx.Interpreter() as runtime:
        run = runtime.routine(_ROUTINE)
        return json.loads(str(run(json.dumps(request), json.dumps(_job), tier)))

@spaces.GPU(duration=_duration, size="large")
def rexx_gpu_large(request, _job):
    return _dispatch(request, _job, "ZEROGPU_LARGE")

@spaces.GPU(duration=_duration, size="xlarge")
def rexx_gpu_xlarge(request, _job):
    return _dispatch(request, _job, "ZEROGPU_XLARGE")

def attach(gr):
    """Call inside the existing Blocks context. Endpoints only; no new UI."""
    for name, fn in (("rexx_gpu_large", rexx_gpu_large),
                     ("rexx_gpu_xlarge", rexx_gpu_xlarge)):
        gr.Button(visible=False).click(
            fn, [gr.JSON(visible=False), gr.JSON(visible=False)],
            gr.JSON(visible=False), api_name=name)
