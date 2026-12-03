# Rexx GPU Hugging Face sphere v0.1-dev1

Architecture: Tom Dyer; implementation: ChatGPT.

## scope
Worker-level implementation on accepted Gpu.cls dev2; shared detached provider kit and Storage Fabric remain unbound. Do not equate fixture or observation with live GpuJob success.

## quota
Native API Client GET https://huggingface.co/api/spaces/zero-gpu/quota with authenticated owner credential; observe base/current/resetsAt/overquotaUsed, do not invent quota or reset. Included-only tier cost; xlarge costs twice large. Unknown paid-use observation fails the conservative standalone canary gate. Authority must make the reservation atomic.

## execution
Rexx validates typed exact FLOAT32/FLOAT64 task, shapes and limits; direct resident PyTorch calls via upstream bridge, CUDA events and actual device/dtype checks. No Python workload source or subprocess.

## space
Small Gradio SDK library only; allocation decorator and bridge entry to installed native Rexx routine. No new hosting application or arbitrary code transport. Private authorised Space and runtime >= r13704 plus upstream bridge required.

## transport
Reuse native existing Space Job v0.3-dev1 and API Client, fixed allowlisted operation, one included-only attempt, typed observation and event ID; no blind retry. Account authority owns exact identity, teardown evidence, metering and durable output commit.

## qualification
37 quota, 24 typed matrix, 5 worker fixture assertions on r13196; 4 actual upstream embedded bridge mock tests and actual local HTTPS Gradio SSE interoperability with mock CUDA. Live HF GPU/account not run.

## canary
Read-only quota before allocation, explicit operator-authorised included-only exclusive canary, C=19 22 43 50, actual device event and quota observations plus local verified digest; no paid hardware mutation or credentials in package.
