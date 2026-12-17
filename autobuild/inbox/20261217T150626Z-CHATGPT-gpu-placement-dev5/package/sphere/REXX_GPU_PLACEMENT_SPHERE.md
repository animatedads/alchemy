# Alchemy GPU placement sphere v0.1-dev5

Architecture: Tom Dyer. Coding and qualification: ChatGPT.

## composition

GpuPlacementProvider, Gpu, GpuProvider. Operator explicitly binds candidates and private persistent root; application remains .Gpu .GpuTask .GpuJob. Fixture opt-in; no mixed modes.

## selection

GpuPlacementCandidate, GpuIntelLocalCandidate, GpuHFIncludedCandidate, GpuColabIncludedCandidate. LOCAL then INCLUDED; exact task precision/model unchanged; ties explicit array order. Intel checks actual choice and local quota, explicit unmetered local only. HF exclusive admission rechecks observed included quota and xlarge cost; Colab included proof absent, automatic dispatch refused. No paid fallback.

## quota

plan, quotaFor. Read-only observation is not reservation. Provider quotas non-additive; aggregate UNKNOWN. HF source verified in LIVE, no paid overage, no active reservation. Local limit not enforced externally.

## routing

GpuPlacementJournal, GpuPlacementTaskKey. Length-framed exact task and immutable route or refusal; AtomicFile FULL file/parent fsync, atomic rename and exact readback before single dispatch. Per-request and dispatch guards, persistent dedicated owner roots. No cross-site lock or power-loss claim.

## recovery

UNCERTAIN, REJECTED, CANCELLED. Repeat submission is status only, no fallback after dispatch attempt. Missing route, provider or changed identity never permits new dispatch. Monotonic state/sequence; actual child receipt remains authoritative. Operator reconciles retained guards, never steals them.

## storage

GpuStorageProvider, GpuFabricOutputAuthority, GpuArtifact. Compose Storage Fabric completion gate outside router; real verified local Fabric object in fixture qualification. Retain all journals, no artifact input materialisation.

## qualification

IntelAcceleratorProvider, HFGpuProvider, ColabGpuProvider. Native policy and journal synthetic tests; Intel controlled observations and actual unsupported signature; real HF detached fixture plus real Fabric. No actual new GPU allocation or account access.

## CPU reference fixture

Explicit CPU_REFERENCE last tier in FIXTURE only, after LOCAL and INCLUDED. Pure Alchemy Maths v0.21 matrix.matmul@1, EXACT FLOAT32 inline; model ANY, zero minimum VRAM. No fallback after possible dispatch. CPU wall time separate; zero accelerator seconds and charges. Never a live qualification.

## native journal

GpuJournalPublication, AtomicFile. Native provider installed at composition/host bootstrap; no ADDRESS SYSTEM in journal. Sibling claim marker prevents re-creation after request-directory loss. Do not mix older writers or remove markers. Local fixture passed 8 native checks; full integration receipt pending. No distributed ownership or actual MI execution claimed.

## Job-to-Node capability binding

GpuJobNodeAdapter, GpuJobNodeCapabilityAssessor, JobNodeAllocator v0.6-network1-zonal3. A GpuTask becomes a JobPlacementRequest with its operation, precision, model and minimum dedicated VRAM bound into reserved GPU.TASK policy tags. A current Storage/Memory zone policy digest is mandatory. Candidate node capability uses complete per-device profiles, so GPU/NPU properties cannot be combined across devices. The assessor does not authenticate profile enrollment. Capability is durable evidence only; live provider engine/quota reservation and remote dispatch remain explicit gates. No physical residency claim follows from the synthetic test.
