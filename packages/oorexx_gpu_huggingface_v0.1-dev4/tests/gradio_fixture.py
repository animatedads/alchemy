"""Local HTTPS interoperability fixture (actual Gradio + ooRexx, fake CUDA)."""
import sys
import pathlib
import importlib.util
import gradio as gr
import spaces
# Test fixture only; real SDK, mocked hardware, never deploy this file.
import fake_cuda_library
path=pathlib.Path(__file__).resolve().parents[1]/"space"/"host_binding.py"
spec=importlib.util.spec_from_file_location("host_binding",path)
host=importlib.util.module_from_spec(spec)
spec.loader.exec_module(host)
# Stand in only CUDA or a remote exception at the boundary; everything
# above (Gradio, HTTPS/SSE, journal adapter, Rexx callback) is real.
actual_large = host.rexx_gpu_large
def fixture_large(request, _job):
    if request["id"] == "GRADIO-SSE-ERROR":
        raise RuntimeError("fixture remote error")
    old = fake_cuda_library.torch.cuda.is_available
    try:
        if request["id"] == "GRADIO-NO-CUDA":
            fake_cuda_library.torch.cuda.is_available = lambda: False
        return actual_large(request, _job)
    finally:
        fake_cuda_library.torch.cuda.is_available = old
host.rexx_gpu_large = fixture_large
with gr.Blocks() as demo:
    host.attach(gr)
demo.queue().launch(server_name="127.0.0.1",server_port=int(sys.argv[1]),
                   ssl_keyfile=sys.argv[2],ssl_certfile=sys.argv[3],
                   ssl_verify=False,show_error=True,quiet=True)
