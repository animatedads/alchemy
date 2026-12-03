# Rexx GPU Colab sphere v0.1-dev1

Architecture: Tom Dyer; implementation: ChatGPT.

## scope
Native ooRexx provider for a named exclusively leased Colab CUDA runtime. Depends on oorexx_gpu v0.1-dev2.

## bridge
Use resident CPython bridge and installed colab_cli library object. No Python subprocesses or Python workload files. Primary upstream bridge requires r13704+; Alchemy Foreign Runtime alternative tested on r13196 with a mock.

## operation
Initial EXACT rank-two FLOAT32/FLOAT64 matrix multiply, no CPU fallback, bounded inline tensors; verify CUDA output and observed CUDA-event time in one remote execution.

## authority
Authority owns durable identity, entitlement, fenced launch, hard-budget enforcement, runtime release, metering and verified output commit. Adapter rejects unbound budget and treats ambiguous effects as unresolved. No remote allocation or purchase in adapter.

## metering
CUDA-event seconds separate from provider charging. Native compute units are not seconds. Idle timeout is not a hard remote cancellation guarantee.

## canary
Existing exclusive authorised bounded session only; C=19,22,43,50 oracle, CUDA device and timing; owner must release session. Observation is not committed managed-job success.

## qualification
39 fixture assertions and 5 actual resident-bridge mock assertions on r13196. Upstream bridge path and credentialed Colab CUDA runtime not run; zero live GPU minutes claimed. Production authority integration remains unbound.
