# Data-zone qualification: primary evidence and deployment gates

Research snapshot: 2026-12-07. Architecture: Tom Dyer. Research: ChatGPT.

The catalogue records candidate service protocols, not approved processing routes. The estate's UKEU policy means United Kingdom plus European Union, not arbitrary geographical Europe, EEA, EFTA or Swiss data centres. US is a separate zone. Unknown classification defaults to UKEU under the existing spec. A product can be registered without being qualified to receive any customer material. A provider's API secret, regional URL, marketing statement or free tier never constitutes consent or residency evidence.

## Published constraints worth enforcing

| Provider | Primary vendor evidence | Implication |
|---|---|---|
| Azure Foundry/OpenAI | [Deployment types](https://learn.microsoft.com/en-us/azure/ai-services/openai/how-to/deployment-types) | Global processing can occur across supported regions; Data Zone deployment processing is bounded to its specified zone, not the resource's country. Regional processing and storage at rest are separate controls. Register actual deployed SKU/type and exact permitted zone. |
| Azure Speech | [Batch submission](https://learn.microsoft.com/en-us/rest/api/speechtotext/transcriptions/submit?view=rest-speechtotext-2025-10-15) | Speech resource location and input/output Blob locations, returned polling URL and signed URL recipients must all be established. |
| AWS Bedrock | [Cross-region inference](https://docs.aws.amazon.com/bedrock/latest/userguide/cross-region-inference.html), [inference profile support](https://docs.aws.amazon.com/bedrock/latest/userguide/inference-profiles-support.html) | Resolve GetInferenceProfile for each source region; enumerate every potential model destination. Unqualified global or cross-region profile must not be used. |
| AWS Transcribe | [Start transcription](https://docs.aws.amazon.com/transcribe/latest/APIReference/API_StartTranscriptionJob.html), [get transcription](https://docs.aws.amazon.com/transcribe/latest/APIReference/API_GetTranscriptionJob.html) | Inspect actual S3 input/output, KMS, IAM and result location. Require nominated output storage. Reject uncontrolled result URLs. |
| Google Cloud | [Locations](https://docs.cloud.google.com/gemini/platform/resources/locations), [data residency](https://docs.cloud.google.com/gemini/platform/resources/data-residency) | Endpoint selection alone does not establish residency. Qualify model and feature by supported processing/storage territory; include every GCS object and long-running operation. |
| Anthropic | [Data residency](https://platform.claude.com/docs/en/manage-claude/data-residency) | Apply the inference geography setting only on supporting models, after verifying the account and actual inference, storage and retention terms. Hosted Claude is a separate deployment of the same model family. |
| Mistral | [Regional inference](https://docs.mistral.ai/inference/regional-inference) | EU endpoint documentation identifies EU and EFTA data centres. Require exact permitted processing territories before equating this with estate UKEU. |
| OpenRouter | [European service](https://openrouter.ai/business/eu/) | Regional offering can include Switzerland and has feature caveats. Separate intermediary from underlying model provider. Disable auto fallback and inspect actual upstream chain. |
| PublicAI | [Inference partners](https://platform.publicai.co/inference-partners-faq) | Multi-provider geographical failover is not a qualified zone. Require deterministic upstream selection, including every failover destination. |
| Deepgram | [Your data](https://developers.deepgram.com/trust-security/your-data) | Global host has no residency guarantee. The provider requires a regional host and mip_opt_out=true for full regional custody; EU does not offer Whisper. |
| AssemblyAI | [Select region](https://www.assemblyai.com/docs/pre-recorded-audio/select-the-region) | EU pre-recorded audio host differs from default. Qualify other products separately, including realtime and LLM gateway. |
| Speechmatics | [Authentication and endpoints](https://docs.speechmatics.com/get-started/authentication) | Regional SaaS batch/realtime deployment and self-hosted deployment are different routes; qualify storage, support, and model telemetry. |

These are provider claims and operational constraints, not a legal opinion or an independent audit. Revalidate at operation/version, account and model level before approval, and after any vendor, policy or endpoint change.

## Required per deployment evidence

A trusted zone administrator records the evidence URI, dated snapshot/hash, account/resource, API/adapter revision, operation and model, actual processing territories, TLS termination, payload-bearing control plane, uploads, output and signed URI retrieval, retained records/caches/backups, deletion guarantee and time, training/opt-out controls, support access, subprocessors, fallback, and logs. Store credentials only as protected vault references. Set an evidence expiry and assign an accountable approver. If any required claim is unknown or expired, keep the deployment non-dispatchable.

A complete registration also includes approved exact HTTPS/WSS hosts and paths, protocol/authentication and credential scopes, model/features, MIME/limits, timeout/rate caps, error mapping, job submit/status/cancel/collect/delete semantics, maximum tariff and budget, and a reproducible synthetic benchmark. Scope every file reference and quote to the tenant, purpose, data zone and immutable payload digest. Any change to deployment or custody invalidates the quote. Redirects, asset URLs, callback targets, provider tools, web retrieval and intermediary fallbacks are new hops, never automatic trust inheritance.

## Adapter patterns, not runnable call authorisations

- **Direct OpenAI transcription:** POST to the approved /v1/audio/transcriptions endpoint, multipart form with model and file; normalise returned text and supported timestamps. Regional eligibility depends on actual audio model and project. No silent CPU retry.
- **Azure Speech:** POST JSON to the versioned batch endpoint with approved signed audio location and locale; parse the returned Location/self; poll authorised host; collect result files under the zone guard; delete the job under the policy. Fast and realtime routes need independent qualification. Synthesis uses a regional host, SSML and audio bytes.
- **AWS Transcribe:** sign service transcribe requests using SigV4 and appropriate session token; submit StartTranscriptionJob with unique job name and approved input/output S3; poll GetTranscriptionJob, collect verified output and reconcile billed audio time. No unbudgeted resubmission on ambiguous timeout.
- **Generated media:** submit a schema-pinned request, capture job ID and provider request ID; poll with bounded backoff or verified signed callbacks; check all asset retrieval URLs and content/type/hash; reconcile generation, storage and egress units. Never expose permanent third-party asset URLs as estate file handles.
- **Second opinions:** same independently qualified task/packet, diverse underlying model families when policy requires independence; register actual family/revision, not just gateway brand. No automatic disclosure of the original conversation or file.

State progression: DISCOVERED -> DOCUMENTED -> ACCOUNT_REGISTERED -> CONTRACT_CHECKED -> ZONE_QUALIFIED -> SYNTHETIC_TESTED -> GRADED -> ENABLED. Evidence and approval may be revoked or expire at any point. This release brings public reference material to DOCUMENTED only, not to ENABLED.
