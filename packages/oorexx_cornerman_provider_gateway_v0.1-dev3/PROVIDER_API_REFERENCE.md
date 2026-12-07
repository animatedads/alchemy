# Cornerman — provider API reference

Research snapshot: 7 December 2026. Architecture: Tom Dyer. Research and documentation: ChatGPT.

**79 services · 56 provider identities · 27 candidate operation types.**

77 external service records have representative official API documentation; two internal estate records describe internal placement interfaces. No live account or deployment is qualified by this report.

**DOCUMENTED** means official sources were consulted for representative operations; it does not certify every discovery capability, API version, model, tariff, or endpoint. Not an exhaustive provider or model list. **ESTATE** means internal interface to be bound to the current estate package. Exact deployment contracts must be verified, including version-specific optional features. Endpoints below are templates/examples, not an egress allowlist.

All tariffs, quota limits, model entitlements, processing locations and retention controls are account-specific and must be verified and dated before the gateway can authorise work. No API keys are present. A key is not consent. A provider can be registered without permitting any payload egress. See CUSTODY_EVIDENCE.md in the package.

## Index

| Service | Candidate capability | Reference status |
|---|---|---|
| [OpenAI — openai-models](#openai-models) | REASON · TEXT · CODE · VISION · EMBED · MODERATE | DOCUMENTED |
| [OpenAI — openai-audio](#openai-audio) | TRANSCRIBE · TTS · REALTIME_TRANSCRIBE | DOCUMENTED |
| [OpenAI — openai-image](#openai-image) | IMAGE_GENERATE · IMAGE_EDIT | DOCUMENTED |
| [OpenAI — openai-video](#openai-video) | VIDEO_GENERATE | DOCUMENTED |
| [Anthropic — anthropic](#anthropic) | REASON · TEXT · CODE · VISION | DOCUMENTED |
| [xAI — xai](#xai) | REASON · TEXT · CODE · VISION · IMAGE_GENERATE | DOCUMENTED |
| [DeepSeek — deepseek](#deepseek) | REASON · TEXT · CODE | DOCUMENTED |
| [Google Gemini — google-gemini](#google-gemini) | REASON · TEXT · CODE · VISION · AUDIO_UNDERSTAND · VIDEO_UNDERSTAND · EMBED | DOCUMENTED |
| [Google Cloud — google-vertex](#google-vertex) | REASON · TEXT · CODE · VISION · EMBED · IMAGE_GENERATE · VIDEO_GENERATE | DOCUMENTED |
| [Google Cloud — google-stt](#google-stt) | TRANSCRIBE · REALTIME_TRANSCRIBE | DOCUMENTED |
| [Google Cloud — google-tts](#google-tts) | TTS | DOCUMENTED |
| [Google Cloud — google-docai](#google-docai) | OCR · DOCUMENT_EXTRACT | DOCUMENTED |
| [Google Cloud — google-vision](#google-vision) | OCR · VISION | DOCUMENTED |
| [Google Cloud — google-translate](#google-translate) | TRANSLATE | DOCUMENTED |
| [Microsoft Azure — azure-foundry](#azure-foundry) | REASON · TEXT · CODE · VISION · EMBED · IMAGE_GENERATE · TRANSCRIBE · TTS | DOCUMENTED |
| [Microsoft Azure — azure-speech](#azure-speech) | TRANSCRIBE · REALTIME_TRANSCRIBE · TTS | DOCUMENTED |
| [Microsoft Azure — azure-document](#azure-document) | OCR · DOCUMENT_EXTRACT | DOCUMENTED |
| [Microsoft Azure — azure-vision](#azure-vision) | VISION · OCR | DOCUMENTED |
| [Microsoft Azure — azure-translator](#azure-translator) | TRANSLATE | DOCUMENTED |
| [Microsoft Azure — azure-search](#azure-search) | SEARCH · RETRIEVE | DOCUMENTED |
| [Amazon AWS — aws-bedrock](#aws-bedrock) | REASON · TEXT · CODE · VISION · EMBED · IMAGE_GENERATE · VIDEO_GENERATE | DOCUMENTED |
| [Amazon AWS — aws-transcribe](#aws-transcribe) | TRANSCRIBE · REALTIME_TRANSCRIBE | DOCUMENTED |
| [Amazon AWS — aws-polly](#aws-polly) | TTS | DOCUMENTED |
| [Amazon AWS — aws-textract](#aws-textract) | OCR · DOCUMENT_EXTRACT | DOCUMENTED |
| [Amazon AWS — aws-rekognition](#aws-rekognition) | VISION · VIDEO_UNDERSTAND | DOCUMENTED |
| [Amazon AWS — aws-translate](#aws-translate) | TRANSLATE | DOCUMENTED |
| [Amazon AWS — aws-comprehend](#aws-comprehend) | CLASSIFY · ENTITY_EXTRACT | DOCUMENTED |
| [Oracle Cloud — oci-genai](#oci-genai) | REASON · TEXT · EMBED | DOCUMENTED |
| [Oracle Cloud — oci-speech](#oci-speech) | TRANSCRIBE | DOCUMENTED |
| [Oracle Cloud — oci-docvision](#oci-docvision) | OCR · DOCUMENT_EXTRACT · VISION | DOCUMENTED |
| [Oracle Cloud — oci-language](#oci-language) | TRANSLATE · CLASSIFY · ENTITY_EXTRACT | DOCUMENTED |
| [IBM — ibm-watsonx](#ibm-watsonx) | REASON · TEXT · CODE · EMBED | DOCUMENTED |
| [IBM — ibm-speech](#ibm-speech) | TRANSCRIBE · TTS | DOCUMENTED |
| [Alibaba Cloud — alibaba-modelstudio](#alibaba-modelstudio) | REASON · TEXT · CODE · VISION · EMBED · TRANSCRIBE · TTS · IMAGE_GENERATE · VIDEO_GENERATE | DOCUMENTED |
| [Mistral AI — mistral](#mistral) | REASON · TEXT · CODE · EMBED · OCR · DOCUMENT_EXTRACT · TRANSCRIBE · TTS | DOCUMENTED |
| [Cohere — cohere](#cohere) | REASON · TEXT · EMBED · RERANK | DOCUMENTED |
| [Hugging Face — huggingface](#huggingface) | REASON · TEXT · CODE · EMBED · TRANSCRIBE · TTS · IMAGE_GENERATE · VISION · CLASSIFY | DOCUMENTED |
| [OpenRouter — openrouter](#openrouter) | REASON · TEXT · CODE · VISION · EMBED · RERANK | DOCUMENTED |
| [Groq — groq](#groq) | REASON · TEXT · CODE · TRANSCRIBE · TTS | DOCUMENTED |
| [Together AI — together](#together) | REASON · TEXT · CODE · EMBED · IMAGE_GENERATE | DOCUMENTED |
| [Fireworks AI — fireworks](#fireworks) | REASON · TEXT · CODE · EMBED · TRANSCRIBE | DOCUMENTED |
| [Cerebras — cerebras](#cerebras) | REASON · TEXT · CODE | DOCUMENTED |
| [SambaNova — sambanova](#sambanova) | REASON · TEXT · CODE | DOCUMENTED |
| [DeepInfra — deepinfra](#deepinfra) | REASON · TEXT · CODE · EMBED · TRANSCRIBE · IMAGE_GENERATE | DOCUMENTED |
| [NVIDIA — nvidia-nim](#nvidia-nim) | REASON · TEXT · CODE · EMBED · RERANK · VISION | DOCUMENTED |
| [Replicate — replicate](#replicate) | REASON · TEXT · TRANSCRIBE · TTS · IMAGE_GENERATE · IMAGE_EDIT · VIDEO_GENERATE | DOCUMENTED |
| [fal.ai — fal](#fal) | IMAGE_GENERATE · IMAGE_EDIT · VIDEO_GENERATE · TRANSCRIBE · TTS | DOCUMENTED |
| [Baseten — baseten](#baseten) | REASON · TEXT · TRANSCRIBE · VISION | DOCUMENTED |
| [Novita AI — novita](#novita) | REASON · TEXT · IMAGE_GENERATE | DOCUMENTED |
| [Nebius — nebius](#nebius) | REASON · TEXT · EMBED · IMAGE_GENERATE | DOCUMENTED |
| [Featherless AI — featherless](#featherless) | REASON · TEXT · CODE | DOCUMENTED |
| [OVHcloud — ovhcloud](#ovhcloud) | REASON · TEXT · EMBED | DOCUMENTED |
| [Scaleway — scaleway](#scaleway) | REASON · TEXT · EMBED | DOCUMENTED |
| [Nscale — nscale](#nscale) | REASON · TEXT · IMAGE_GENERATE | DOCUMENTED |
| [WaveSpeed — wavespeed](#wavespeed) | IMAGE_GENERATE · VIDEO_GENERATE | DOCUMENTED |
| [PublicAI — publicai](#publicai) | REASON · TEXT | DOCUMENTED |
| [Z.ai — zai](#zai) | REASON · TEXT · CODE · VISION | DOCUMENTED |
| [Deepgram — deepgram](#deepgram) | TRANSCRIBE · REALTIME_TRANSCRIBE · TTS | DOCUMENTED |
| [AssemblyAI — assemblyai](#assemblyai) | TRANSCRIBE · REALTIME_TRANSCRIBE | DOCUMENTED |
| [ElevenLabs — elevenlabs](#elevenlabs) | TRANSCRIBE · TTS · DUB · SOUND_GENERATE · MUSIC_GENERATE | DOCUMENTED |
| [Luma AI — luma](#luma) | IMAGE_GENERATE · VIDEO_GENERATE | DOCUMENTED |
| [Runway — runway](#runway) | IMAGE_GENERATE · VIDEO_GENERATE | DOCUMENTED |
| [Black Forest Labs — bfl](#bfl) | IMAGE_GENERATE · IMAGE_EDIT | DOCUMENTED |
| [Stability AI — stability](#stability) | IMAGE_GENERATE · IMAGE_EDIT | DOCUMENTED |
| [Perplexity — perplexity](#perplexity) | SEARCH · REASON · TEXT | DOCUMENTED |
| [Tavily — tavily](#tavily) | SEARCH · WEB_EXTRACT | DOCUMENTED |
| [Brave Search — brave](#brave) | SEARCH | DOCUMENTED |
| [Exa — exa](#exa) | SEARCH · WEB_EXTRACT | DOCUMENTED |
| [DeepL — deepl](#deepl) | TRANSLATE | DOCUMENTED |
| [Voyage AI — voyage](#voyage) | EMBED · RERANK | DOCUMENTED |
| [Jina AI — jina](#jina) | EMBED · RERANK · WEB_EXTRACT | DOCUMENTED |
| [Mathpix — mathpix](#mathpix) | OCR · DOCUMENT_EXTRACT | DOCUMENTED |
| [Mindee — mindee](#mindee) | OCR · DOCUMENT_EXTRACT | DOCUMENTED |
| [Cartesia — cartesia](#cartesia) | TTS · TRANSCRIBE · REALTIME_TRANSCRIBE | DOCUMENTED |
| [Speechmatics — speechmatics](#speechmatics) | TRANSCRIBE · REALTIME_TRANSCRIBE | DOCUMENTED |
| [Modal — modal](#modal) | CUSTOM_COMPUTE | DOCUMENTED |
| [RunPod — runpod](#runpod) | CUSTOM_COMPUTE | DOCUMENTED |
| [RexxOS GPU fabric — estate-gpu](#estate-gpu) | CUSTOM_COMPUTE · TRANSCRIBE · IMAGE_GENERATE | ESTATE |
| [RexxOS node fabric — estate-local](#estate-local) | CUSTOM_COMPUTE · TRANSCRIBE · OCR | ESTATE |

## openai-models

**OpenAI** — DOCUMENTED; RESPONSES

- **Candidate tasks:** REASON, TEXT, CODE, VISION, EMBED, MODERATE.
- **Endpoint template:** `https://api.openai.com/v1`.
- **Auth:** `Authorization: Bearer <key>`.
- **Required registration metadata:** project; organization optional; exact model/revision; access tier.
- **Representative operations:** `POST /responses; POST /embeddings; POST /moderations; GET /models`.
- **Request/result contract:** `responses: model,input,instructions,max_output_tokens -> output items,usage,input/output tokens; embeddings: model,input -> data[].embedding; moderation: input -> results[]`.
- **Lifecycle:** JSON; SSE where supported; stored responses retrieve/delete if enabled.
- **Billing units to verify:** input output cached tokens; embedding tokens; tool charges.
- **Data-zone gate:** Check project data residency, regional API host, processing eligibility, tool execution, stored response policy. No remote tools by default.
- **Official references:**
  - [https://developers.openai.com/api/reference/resources/responses/methods/create](https://developers.openai.com/api/reference/resources/responses/methods/create)
  - [https://developers.openai.com/api/docs/models](https://developers.openai.com/api/docs/models)

## openai-audio

**OpenAI** — DOCUMENTED; MULTIPART_AUDIO

- **Candidate tasks:** TRANSCRIBE, TTS, REALTIME_TRANSCRIBE.
- **Endpoint template:** `https://api.openai.com/v1`.
- **Auth:** `Authorization: Bearer <key>`.
- **Required registration metadata:** project; exact audio model; response format; realtime entitlement.
- **Representative operations:** `POST /audio/transcriptions; POST /audio/speech; realtime endpoint is separately qualified`.
- **Request/result contract:** `multipart file,model,language and response_format where supported -> text/segments or stream; TTS JSON model,input,voice -> audio bytes`.
- **Lifecycle:** HTTP multipart/JSON; realtime WS separately.
- **Billing units to verify:** audio seconds or audio tokens; TTS characters/tokens depending on model.
- **Data-zone gate:** Check audio model residency, retention of uploaded files and any realtime session.
- **Official references:**
  - [https://developers.openai.com/api/reference/resources/audio/subresources/transcriptions/methods/create](https://developers.openai.com/api/reference/resources/audio/subresources/transcriptions/methods/create)
  - [https://developers.openai.com/api/docs/guides/speech-to-text](https://developers.openai.com/api/docs/guides/speech-to-text)

## openai-image

**OpenAI** — DOCUMENTED; MEDIA_HTTP

- **Candidate tasks:** IMAGE_GENERATE, IMAGE_EDIT.
- **Endpoint template:** `https://api.openai.com/v1`.
- **Auth:** `Authorization: Bearer <key>`.
- **Required registration metadata:** project; exact image model; supported size/quality.
- **Representative operations:** `POST /images/generations; POST /images/edits`.
- **Request/result contract:** `generation JSON model,prompt,size,quality -> image data or URL depending on model; edit multipart input image plus prompt`.
- **Lifecycle:** synchronous or streaming per model; fetch output only via approved host.
- **Billing units to verify:** image output units or input/output image tokens.
- **Data-zone gate:** Check image input, output, CDN and storage residency; do not assume text residency applies.
- **Official references:**
  - [https://developers.openai.com/api/reference/resources/images/methods/generate](https://developers.openai.com/api/reference/resources/images/methods/generate)
  - [https://developers.openai.com/api/docs/models](https://developers.openai.com/api/docs/models)

## openai-video

**OpenAI** — DOCUMENTED; ASYNC_MEDIA

- **Candidate tasks:** VIDEO_GENERATE.
- **Endpoint template:** `https://api.openai.com/v1`.
- **Auth:** `Authorization: Bearer <key>`.
- **Required registration metadata:** project; exact video model; asset allowance.
- **Representative operations:** `POST /videos; GET /videos/{video_id}; GET /videos/{video_id}/content`.
- **Request/result contract:** `prompt,model,seconds,size and permitted reference -> job id,status; content -> video bytes`.
- **Lifecycle:** asynchronous status polling and content retrieval; delete where supported.
- **Billing units to verify:** video seconds/quality/model.
- **Data-zone gate:** Check access and availability; video processing, generated asset storage and retention separately.
- **Official references:**
  - [https://developers.openai.com/api/reference/resources/videos/methods/create](https://developers.openai.com/api/reference/resources/videos/methods/create)

## anthropic

**Anthropic** — DOCUMENTED; MESSAGES

- **Candidate tasks:** REASON, TEXT, CODE, VISION.
- **Endpoint template:** `https://api.anthropic.com/v1`.
- **Auth:** `x-api-key: <key> or supported OAuth/bearer; anthropic-version pinned to the chosen API contract`.
- **Required registration metadata:** workspace; organization; model; version header; service tier.
- **Representative operations:** `POST /messages; POST /messages/count_tokens; GET /models`.
- **Request/result contract:** `model,max_tokens,messages,system -> content blocks,stop_reason,usage; tool calls are proposals only`.
- **Lifecycle:** JSON or SSE; batch and file APIs separate and opt-in.
- **Billing units to verify:** input output cache write/read tokens; tools.
- **Data-zone gate:** Confirm region and processing/retention for chosen version and workspace; disable built-in tools if not qualified. Hosted Claude on Azure or Bedrock is a distinct deployment, not a different underlying family. inference_geo support is model-specific and must be bound to the actual request.
- **Official references:**
  - [https://platform.claude.com/docs/en/api/messages/create](https://platform.claude.com/docs/en/api/messages/create)
  - [https://platform.claude.com/docs/en/manage-claude/data-residency](https://platform.claude.com/docs/en/manage-claude/data-residency)

## xai

**xAI** — DOCUMENTED; RESPONSES

- **Candidate tasks:** REASON, TEXT, CODE, VISION, IMAGE_GENERATE.
- **Endpoint template:** `https://api.x.ai/v1`.
- **Auth:** `Authorization: Bearer <inference key>`.
- **Required registration metadata:** team; model; scope; separate management key must not be used for inference.
- **Representative operations:** `POST /responses; POST /chat/completions; POST /images/generations; GET /models`.
- **Request/result contract:** `model,input or messages -> output items or choices,usage; image prompt/model -> asset`.
- **Lifecycle:** JSON/SSE; image API separate schema.
- **Billing units to verify:** input output cached tokens; image units; tool calls.
- **Data-zone gate:** Global host alone proves no location; require provider deployment and tool/CDN restrictions.
- **Official references:**
  - [https://docs.grok.com/developers/rest-api-reference/inference](https://docs.grok.com/developers/rest-api-reference/inference)

## deepseek

**DeepSeek** — DOCUMENTED; CHAT

- **Candidate tasks:** REASON, TEXT, CODE.
- **Endpoint template:** `https://api.deepseek.com`.
- **Auth:** `Authorization: Bearer <key>`.
- **Required registration metadata:** account; exact model identifier; budget; context and reasoning settings.
- **Representative operations:** `POST /chat/completions; GET /models`.
- **Request/result contract:** `model,messages,max_tokens,stream -> choices[].message.content or reasoning_content,usage`.
- **Lifecycle:** JSON or SSE.
- **Billing units to verify:** input cache hit/miss and output tokens.
- **Data-zone gate:** Do not presume geography from API domain; default unknown and exclude restricted data.
- **Official references:**
  - [https://api-docs.deepseek.com/api/create-chat-completion/](https://api-docs.deepseek.com/api/create-chat-completion/)
  - [https://api-docs.deepseek.com/api/list-models/](https://api-docs.deepseek.com/api/list-models/)
  - [https://api-docs.deepseek.com/quick_start/pricing/](https://api-docs.deepseek.com/quick_start/pricing/)

## google-gemini

**Google Gemini** — DOCUMENTED; GEMINI

- **Candidate tasks:** REASON, TEXT, CODE, VISION, AUDIO_UNDERSTAND, VIDEO_UNDERSTAND, EMBED.
- **Endpoint template:** `https://generativelanguage.googleapis.com/v1beta`.
- **Auth:** `x-goog-api-key: <key>`.
- **Required registration metadata:** AI Studio project; model ID; API version; billing tier.
- **Representative operations:** `POST /models/{model}:generateContent; POST /models/{model}:streamGenerateContent; POST /models/{model}:embedContent; GET /models`.
- **Request/result contract:** `contents[].parts with text or supported inline/file data; generationConfig -> candidates[].content.parts,usageMetadata`.
- **Lifecycle:** JSON/SSE; file upload and live API separate.
- **Billing units to verify:** modality-specific input output tokens; embeddings; tool calls.
- **Data-zone gate:** Consumer/free or paid API terms differ; no sovereign qualification from API key alone. Verify files, grounding and tools.
- **Official references:**
  - [https://aistudio.google.com/api-reference/generate-content](https://aistudio.google.com/api-reference/generate-content)
  - [https://aistudio.google.com/api-reference/models](https://aistudio.google.com/api-reference/models)

## google-vertex

**Google Cloud** — DOCUMENTED; VERTEX

- **Candidate tasks:** REASON, TEXT, CODE, VISION, EMBED, IMAGE_GENERATE, VIDEO_GENERATE.
- **Endpoint template:** `https://{location}-aiplatform.googleapis.com/{version}`.
- **Auth:** `Authorization: Bearer <Google OAuth access token>`.
- **Required registration metadata:** project; location; publisher/model; endpoint or deployment; service-account/workload identity.
- **Representative operations:** `POST /projects/{project}/locations/{location}/publishers/{publisher}/models/{model}:generateContent (v1); :predict or :predictLongRunning (version/model-specific); poll operation`.
- **Request/result contract:** `contents and generationConfig or instances/parameters -> candidates or predictions; async operation name and output`.
- **Lifecycle:** JSON, SSE or long-running operation; media model schemas separately verified.
- **Billing units to verify:** tokens; images; video seconds; GPU/storage.
- **Data-zone gate:** Regional endpoint alone does not prove residency; qualify actual model/feature processing geography, storage, GCS, and long-running operation retention; no global fallback.
- **Official references:**
  - [https://docs.cloud.google.com/gemini-enterprise-agent-platform/reference/rest/v1beta1/projects.locations.publishers.models](https://docs.cloud.google.com/gemini-enterprise-agent-platform/reference/rest/v1beta1/projects.locations.publishers.models)
  - [https://docs.cloud.google.com/gemini-enterprise-agent-platform/models/start](https://docs.cloud.google.com/gemini-enterprise-agent-platform/models/start)
  - [https://docs.cloud.google.com/gemini/platform/resources/locations](https://docs.cloud.google.com/gemini/platform/resources/locations)
  - [https://docs.cloud.google.com/gemini/platform/resources/data-residency](https://docs.cloud.google.com/gemini/platform/resources/data-residency)

## google-stt

**Google Cloud** — DOCUMENTED; GOOGLE_SPEECH

- **Candidate tasks:** TRANSCRIBE, REALTIME_TRANSCRIBE.
- **Endpoint template:** `https://{qualified-speech-endpoint}/v2`.
- **Auth:** `Authorization: Bearer <Google OAuth access token>`.
- **Required registration metadata:** project; location; recognizer ID; service account; model/language; GCS bucket for batch.
- **Representative operations:** `POST /projects/{project}/locations/{location}/recognizers/{recognizer}:recognize; :batchRecognize; GET operation name; StreamingRecognize gRPC`.
- **Request/result contract:** `config,content or uri -> results[].alternatives; batch files,recognitionOutputConfig -> operation; collect result`.
- **Lifecycle:** synchronous or LRO; bidirectional RPC separately.
- **Billing units to verify:** audio seconds/channels/model; batch and storage.
- **Data-zone gate:** Use documented regional speech host and recognizer; same-zone GCS and output. Global endpoint not approved by location label alone.
- **Official references:**
  - [https://docs.cloud.google.com/speech-to-text/docs/reference/rest/v2/projects.locations.recognizers/recognize](https://docs.cloud.google.com/speech-to-text/docs/reference/rest/v2/projects.locations.recognizers/recognize)
  - [https://docs.cloud.google.com/speech-to-text/docs/reference/rest/v2/projects.locations.recognizers/batchRecognize](https://docs.cloud.google.com/speech-to-text/docs/reference/rest/v2/projects.locations.recognizers/batchRecognize)

## google-tts

**Google Cloud** — DOCUMENTED; GOOGLE_SPEECH

- **Candidate tasks:** TTS.
- **Endpoint template:** `https://texttospeech.googleapis.com/v1`.
- **Auth:** `Authorization: Bearer <Google OAuth access token>`.
- **Required registration metadata:** project; voice/language; audio config; eligible region.
- **Representative operations:** `POST /text:synthesize; GET /voices`.
- **Request/result contract:** `input.text or ssml,voice,audioConfig -> audioContent base64`.
- **Lifecycle:** synchronous; long audio separate.
- **Billing units to verify:** characters or tokens by voice/model.
- **Data-zone gate:** Qualify voice endpoint and audio handling; global default is illustrative not sovereign.
- **Official references:**
  - [https://docs.cloud.google.com/text-to-speech/docs/reference/rest/v1/text/synthesize](https://docs.cloud.google.com/text-to-speech/docs/reference/rest/v1/text/synthesize)

## google-docai

**Google Cloud** — DOCUMENTED; ASYNC_DOCUMENT

- **Candidate tasks:** OCR, DOCUMENT_EXTRACT.
- **Endpoint template:** `https://{location}-documentai.googleapis.com/v1`.
- **Auth:** `Authorization: Bearer <Google OAuth access token>`.
- **Required registration metadata:** project; processor ID/version; location; GCS bucket; IAM role.
- **Representative operations:** `POST /projects/{project}/locations/{location}/processors/{processor}:process; :batchProcess; GET operation name`.
- **Request/result contract:** `rawDocument bytes/mime or GCS reference -> document text,entities,pages; batch -> LRO + GCS output`.
- **Lifecycle:** sync or long-running.
- **Billing units to verify:** pages and processor type; storage.
- **Data-zone gate:** EU processor location documented for storage/processing; separately verify GCS, client access, support, backups, retention and every hop.
- **Official references:**
  - [https://docs.cloud.google.com/document-ai/docs/reference/rest/v1/projects.locations.processors/batchProcess](https://docs.cloud.google.com/document-ai/docs/reference/rest/v1/projects.locations.processors/batchProcess)
  - [https://docs.cloud.google.com/document-ai/docs/setup](https://docs.cloud.google.com/document-ai/docs/setup)
  - [https://docs.cloud.google.com/document-ai/docs/send-request](https://docs.cloud.google.com/document-ai/docs/send-request)

## google-vision

**Google Cloud** — DOCUMENTED; DOCUMENT_HTTP

- **Candidate tasks:** OCR, VISION.
- **Endpoint template:** `https://vision.googleapis.com/v1`.
- **Auth:** `Authorization: Bearer <Google OAuth access token>`.
- **Required registration metadata:** project; features; custom endpoint/location if supported.
- **Representative operations:** `POST /images:annotate`.
- **Request/result contract:** `requests[].image.content/uri,features -> responses[].textAnnotations/fullTextAnnotation/labels`.
- **Lifecycle:** sync; async image/file routes separately.
- **Billing units to verify:** feature invocations and images/pages.
- **Data-zone gate:** Require location-specific feature support and storage proof; do not use global endpoint for restricted data without evidence.
- **Official references:**
  - [https://docs.cloud.google.com/vision/docs/reference/rest/v1/images/annotate](https://docs.cloud.google.com/vision/docs/reference/rest/v1/images/annotate)

## google-translate

**Google Cloud** — DOCUMENTED; DOCUMENT_HTTP

- **Candidate tasks:** TRANSLATE.
- **Endpoint template:** `https://translation.googleapis.com/v3`.
- **Auth:** `Authorization: Bearer <Google OAuth access token>`.
- **Required registration metadata:** project; location; glossary/model; target languages.
- **Representative operations:** `POST /projects/{project}/locations/{location}:translateText; batchTranslateText per location`.
- **Request/result contract:** `contents,sourceLanguageCode,targetLanguageCode,mimeType -> translations[]; batch -> LRO/GCS`.
- **Lifecycle:** sync or LRO.
- **Billing units to verify:** characters/tokens/model; pages or document units; storage.
- **Data-zone gate:** Check location, glossary, batch object stores and model tier.
- **Official references:**
  - [https://docs.cloud.google.com/translate/docs/reference/rest/v3/projects/translateText](https://docs.cloud.google.com/translate/docs/reference/rest/v3/projects/translateText)

## azure-foundry

**Microsoft Azure** — DOCUMENTED; AZURE_DEPLOYMENT

- **Candidate tasks:** REASON, TEXT, CODE, VISION, EMBED, IMAGE_GENERATE, TRANSCRIBE, TTS.
- **Endpoint template:** `https://{resource}.openai.azure.com/openai/v1`.
- **Auth:** `api-key: <resource key> or Bearer <Entra token> audience https://cognitiveservices.azure.com/.default (verify endpoint)`.
- **Required registration metadata:** subscription; tenant; resource; region; deployment name; model deployment type; version; key or service principal.
- **Representative operations:** `POST /responses; POST /chat/completions; /embeddings; model-specific /audio/transcriptions and /images/generations only where supported`.
- **Request/result contract:** `OpenAI-like schema but model means Azure deployment; output/usage mapped per API; no automatic cross-resource switch`.
- **Lifecycle:** JSON/SSE; audio multipart and image/media per deployment contract.
- **Billing units to verify:** tokens; audio units; images; provisioned capacity.
- **Data-zone gate:** Regional vs global/data-zone deployments materially differ. Register actual resource and deployment processing geography, not subscription billing country. Data Zone deploys to a specified zone; Global processing may occur in any supported region. Storage at rest and processing must be assessed independently.
- **Official references:**
  - [https://learn.microsoft.com/en-us/azure/foundry/openai/latest](https://learn.microsoft.com/en-us/azure/foundry/openai/latest)
  - [https://learn.microsoft.com/en-us/azure/ai-foundry/how-to/integrate-with-other-apps](https://learn.microsoft.com/en-us/azure/ai-foundry/how-to/integrate-with-other-apps)
  - [https://learn.microsoft.com/en-us/azure/ai-services/openai/how-to/deployment-types](https://learn.microsoft.com/en-us/azure/ai-services/openai/how-to/deployment-types)

## azure-speech

**Microsoft Azure** — DOCUMENTED; AZURE_SPEECH

- **Candidate tasks:** TRANSCRIBE, REALTIME_TRANSCRIBE, TTS.
- **Endpoint template:** `https://{region}.api.cognitive.microsoft.com ; https://{region}.tts.speech.microsoft.com`.
- **Auth:** `Ocp-Apim-Subscription-Key: <key> or supported bearer/Entra token`.
- **Required registration metadata:** subscription; resource; region; locale; voice/model; version; input/output Blob containers.
- **Representative operations:** `POST /speechtotext/transcriptions:submit?api-version=2025-10-15; GET returned Location and files; POST /cognitiveservices/v1 on TTS host`.
- **Request/result contract:** `batch JSON contentUrls or container + locale/properties -> created job,self; TTS SSML with output-format header -> audio`.
- **Lifecycle:** batch polling/status/file retrieval; fast or realtime STT separately; TTS sync binary.
- **Billing units to verify:** audio duration/channels; TTS characters; storage.
- **Data-zone gate:** Check speech regional processing, signed Blob URLs, output location and result retention; no arbitrary URL.
- **Official references:**
  - [https://learn.microsoft.com/en-us/rest/api/speechtotext/transcriptions/submit?view=rest-speechtotext-2025-10-15](https://learn.microsoft.com/en-us/rest/api/speechtotext/transcriptions/submit?view=rest-speechtotext-2025-10-15)
  - [https://learn.microsoft.com/en-us/azure/ai-services/speech-service/rest-text-to-speech](https://learn.microsoft.com/en-us/azure/ai-services/speech-service/rest-text-to-speech)

## azure-document

**Microsoft Azure** — DOCUMENTED; ASYNC_DOCUMENT

- **Candidate tasks:** OCR, DOCUMENT_EXTRACT.
- **Endpoint template:** `https://{resource}.cognitiveservices.azure.com`.
- **Auth:** `Ocp-Apim-Subscription-Key: <key> or supported Entra token`.
- **Required registration metadata:** resource; region; modelId; API version; storage if used.
- **Representative operations:** `POST /documentintelligence/documentModels/{modelId}:analyze?api-version=2024-11-30; GET /documentintelligence/documentModels/{modelId}/analyzeResults/{resultId}?api-version=2024-11-30`.
- **Request/result contract:** `binary or JSON base64/urlSource as allowed -> Operation-Location; status and analyzeResult documents,pages,fields`.
- **Lifecycle:** 202 async, poll operation, retrieve; deletion if supported.
- **Billing units to verify:** pages/model; optional features.
- **Data-zone gate:** Pin resource+API; enforce same-zone URL/source, poll location, service retention.
- **Official references:**
  - [https://learn.microsoft.com/en-us/azure/ai-services/document-intelligence/quickstarts/get-started-sdks-rest-api?view=doc-intel-4.0.0](https://learn.microsoft.com/en-us/azure/ai-services/document-intelligence/quickstarts/get-started-sdks-rest-api?view=doc-intel-4.0.0)

## azure-vision

**Microsoft Azure** — DOCUMENTED; DOCUMENT_HTTP

- **Candidate tasks:** VISION, OCR.
- **Endpoint template:** `https://{resource}.cognitiveservices.azure.com`.
- **Auth:** `Ocp-Apim-Subscription-Key: <key> or supported Entra`.
- **Required registration metadata:** resource; region; features; API version.
- **Representative operations:** `POST /computervision/imageanalysis:analyze?api-version=2024-02-01&features={features} (version route must match selected reference)`.
- **Request/result contract:** `binary or JSON URL -> requested feature objects and metadata`.
- **Lifecycle:** sync; version-specific.
- **Billing units to verify:** image and feature transaction.
- **Data-zone gate:** Check current version availability and model/feature custody; no public URL storage by default.
- **Official references:**
  - [https://learn.microsoft.com/en-us/rest/api/computervision/image-analysis/analyze-image](https://learn.microsoft.com/en-us/rest/api/computervision/image-analysis/analyze-image)

## azure-translator

**Microsoft Azure** — DOCUMENTED; DOCUMENT_HTTP

- **Candidate tasks:** TRANSLATE.
- **Endpoint template:** `https://api.cognitive.microsofttranslator.com ; https://{resource}.cognitiveservices.azure.com`.
- **Auth:** `Ocp-Apim-Subscription-Key and region header where required; supported bearer alternatives`.
- **Required registration metadata:** subscription; regional/custom resource; source/target language; glossary; storage.
- **Representative operations:** `POST /translate?api-version=3.0&to={language}; POST /translator/document:translate?api-version=2026-03-01; batch document operations per version`.
- **Request/result contract:** `JSON array Text -> translations; document multipart -> translated file or batch job`.
- **Lifecycle:** sync text/document; batch async with Blob.
- **Billing units to verify:** characters; document/custom-model units; storage.
- **Data-zone gate:** Global translator not automatically zonal. Verify regional resource, translation model and input/output containers.
- **Official references:**
  - [https://learn.microsoft.com/en-gb/azure/ai-services/translator/text-translation/quickstart/rest-api](https://learn.microsoft.com/en-gb/azure/ai-services/translator/text-translation/quickstart/rest-api)
  - [https://learn.microsoft.com/en-us/azure/ai-services/translator/document-translation/latest/rest-api/guide-overview](https://learn.microsoft.com/en-us/azure/ai-services/translator/document-translation/latest/rest-api/guide-overview)

## azure-search

**Microsoft Azure** — DOCUMENTED; SEARCH_HTTP

- **Candidate tasks:** SEARCH, RETRIEVE.
- **Endpoint template:** `https://{service}.search.windows.net`.
- **Auth:** `api-key: <query key> or scoped Entra bearer; never admin key for read-only`.
- **Required registration metadata:** search resource; region; index; API version; query role.
- **Representative operations:** `POST /indexes/{index}/docs/search?api-version={version}; GET /indexes/{index}/docs/{key}?api-version={version}`.
- **Request/result contract:** `search,filter,top or vectorQueries where supported -> value[] with scores/documents`.
- **Lifecycle:** sync; index ingestion separate restricted role.
- **Billing units to verify:** service capacity/SU; semantic ranking and embedding add-ons.
- **Data-zone gate:** Index and integrated vectorizer locations, private data and indexing/backup policy; no uncontrolled connector.
- **Official references:**
  - [https://learn.microsoft.com/en-us/rest/api/searchservice/indexer-operations](https://learn.microsoft.com/en-us/rest/api/searchservice/indexer-operations)
  - [https://learn.microsoft.com/azure/search/search-security-api-keys](https://learn.microsoft.com/azure/search/search-security-api-keys)

## aws-bedrock

**Amazon AWS** — DOCUMENTED; BEDROCK

- **Candidate tasks:** REASON, TEXT, CODE, VISION, EMBED, IMAGE_GENERATE, VIDEO_GENERATE.
- **Endpoint template:** `https://bedrock-runtime.{region}.amazonaws.com`.
- **Auth:** `AWS SigV4 signing service bedrock; supported Bedrock bearer API keys where documented`.
- **Required registration metadata:** AWS account; IAM role/session credentials or scoped bearer; region; modelId/inference profile; output bucket.
- **Representative operations:** `POST /model/{modelId}/converse; /model/{modelId}/invoke; /async-invoke; GetAsyncInvoke; model availability discovery`.
- **Request/result contract:** `messages,system,inferenceConfig -> output.message.content,usage,metrics; invoke provider-specific body; async outputDataConfig -> invocationArn`.
- **Lifecycle:** sync/stream or async S3.
- **Billing units to verify:** tokens/images/video units; provisioned throughput; storage.
- **Data-zone gate:** No global endpoint/fallback or cross-region profile unless all destinations qualified; verify model vendor, S3, logs and guardrails. Resolve actual GetInferenceProfile destinations from each source region.
- **Official references:**
  - [https://docs.aws.amazon.com/bedrock/latest/APIReference/API_runtime_Converse.html](https://docs.aws.amazon.com/bedrock/latest/APIReference/API_runtime_Converse.html)
  - [https://docs.aws.amazon.com/bedrock/latest/APIReference/API_runtime_StartAsyncInvoke.html](https://docs.aws.amazon.com/bedrock/latest/APIReference/API_runtime_StartAsyncInvoke.html)
  - [https://docs.aws.amazon.com/bedrock/latest/userguide/models-endpoint-availability.html](https://docs.aws.amazon.com/bedrock/latest/userguide/models-endpoint-availability.html)
  - [https://docs.aws.amazon.com/bedrock/latest/userguide/inference-profiles-support.html](https://docs.aws.amazon.com/bedrock/latest/userguide/inference-profiles-support.html)

## aws-transcribe

**Amazon AWS** — DOCUMENTED; AWS_JOB

- **Candidate tasks:** TRANSCRIBE, REALTIME_TRANSCRIBE.
- **Endpoint template:** `https://transcribe.{region}.amazonaws.com`.
- **Auth:** `AWS SigV4 service transcribe; session token if temporary`.
- **Required registration metadata:** account; role; region; input/output S3/KMS; language; unique job name.
- **Representative operations:** `AWS JSON StartTranscriptionJob; GetTranscriptionJob; DeleteTranscriptionJob; streaming separate StartStreamTranscription`.
- **Request/result contract:** `TranscriptionJobName,Media.MediaFileUri,LanguageCode/identify-language settings,OutputBucketName -> TranscriptionJob; poll status then transcript URI`.
- **Lifecycle:** submit/poll/collect; stream separately.
- **Billing units to verify:** audio seconds/channels; storage.
- **Data-zone gate:** Mandate approved output bucket and KMS, not default unmanaged output; pin streaming endpoint independently.
- **Official references:**
  - [https://docs.aws.amazon.com/transcribe/latest/APIReference/API_StartTranscriptionJob.html](https://docs.aws.amazon.com/transcribe/latest/APIReference/API_StartTranscriptionJob.html)
  - [https://docs.aws.amazon.com/transcribe/latest/APIReference/API_GetTranscriptionJob.html](https://docs.aws.amazon.com/transcribe/latest/APIReference/API_GetTranscriptionJob.html)

## aws-polly

**Amazon AWS** — DOCUMENTED; AWS_BINARY

- **Candidate tasks:** TTS.
- **Endpoint template:** `https://polly.{region}.amazonaws.com`.
- **Auth:** `AWS SigV4 service polly`.
- **Required registration metadata:** account; role; region; engine; voice; output format.
- **Representative operations:** `POST /v1/speech (SynthesizeSpeech); DescribeVoices; long synthesis task separately`.
- **Request/result contract:** `Text,VoiceId,OutputFormat,Engine -> audio stream; speech marks if requested`.
- **Lifecycle:** sync bytes; async task for longer jobs.
- **Billing units to verify:** characters/engine; storage for async.
- **Data-zone gate:** Regional engine/voice support, S3 for long output and key policy.
- **Official references:**
  - [https://docs.aws.amazon.com/polly/latest/APIReference/API_SynthesizeSpeech.html](https://docs.aws.amazon.com/polly/latest/APIReference/API_SynthesizeSpeech.html)

## aws-textract

**Amazon AWS** — DOCUMENTED; AWS_JOB

- **Candidate tasks:** OCR, DOCUMENT_EXTRACT.
- **Endpoint template:** `https://textract.{region}.amazonaws.com`.
- **Auth:** `AWS SigV4 service textract`.
- **Required registration metadata:** account; role; region; input/output S3; KMS; feature types.
- **Representative operations:** `AWS JSON AnalyzeDocument/DetectDocumentText; StartDocumentAnalysis; GetDocumentAnalysis`.
- **Request/result contract:** `Document bytes or S3Object,FeatureTypes -> Blocks; async DocumentLocation -> JobId; paginate NextToken`.
- **Lifecycle:** sync or async poll; SNS optional and must be qualified.
- **Billing units to verify:** pages and analysis features; storage.
- **Data-zone gate:** Input/output S3, SNS/SQS, KMS and regional endpoint; no cross-zone callback.
- **Official references:**
  - [https://docs.aws.amazon.com/textract/latest/APIReference/API_StartDocumentAnalysis.html](https://docs.aws.amazon.com/textract/latest/APIReference/API_StartDocumentAnalysis.html)

## aws-rekognition

**Amazon AWS** — DOCUMENTED; AWS_JOB

- **Candidate tasks:** VISION, VIDEO_UNDERSTAND.
- **Endpoint template:** `https://rekognition.{region}.amazonaws.com`.
- **Auth:** `AWS SigV4 service rekognition`.
- **Required registration metadata:** account; role; region; S3; operation.
- **Representative operations:** `AWS JSON DetectLabels; StartLabelDetection; GetLabelDetection`.
- **Request/result contract:** `image bytes or S3Object; video Video.S3Object -> JobId; labels with timestamps`.
- **Lifecycle:** sync images; async video; paginate results.
- **Billing units to verify:** images/video minutes; feature units.
- **Data-zone gate:** Qualify S3/KMS and notifications; no biometric identification beyond separately authorised specifications.
- **Official references:**
  - [https://docs.aws.amazon.com/rekognition/latest/APIReference/API_StartLabelDetection.html](https://docs.aws.amazon.com/rekognition/latest/APIReference/API_StartLabelDetection.html)

## aws-translate

**Amazon AWS** — DOCUMENTED; AWS_JSON

- **Candidate tasks:** TRANSLATE.
- **Endpoint template:** `https://translate.{region}.amazonaws.com`.
- **Auth:** `AWS SigV4 service translate`.
- **Required registration metadata:** account; role; region; language; terminology.
- **Representative operations:** `AWS JSON TranslateText; StartTextTranslationJob/DescribeTextTranslationJob separately`.
- **Request/result contract:** `Text,SourceLanguageCode,TargetLanguageCode -> TranslatedText,language codes`.
- **Lifecycle:** sync or batch S3.
- **Billing units to verify:** characters; storage.
- **Data-zone gate:** Check regional language/model and terminology storage; batch requires same-zone buckets.
- **Official references:**
  - [https://docs.aws.amazon.com/translate/latest/APIReference/API_TranslateText.html](https://docs.aws.amazon.com/translate/latest/APIReference/API_TranslateText.html)

## aws-comprehend

**Amazon AWS** — DOCUMENTED; AWS_JSON

- **Candidate tasks:** CLASSIFY, ENTITY_EXTRACT.
- **Endpoint template:** `https://comprehend.{region}.amazonaws.com`.
- **Auth:** `AWS SigV4 service comprehend`.
- **Required registration metadata:** account; role; region; feature/model or endpoint ARN.
- **Representative operations:** `AWS JSON DetectEntities; DetectSentiment; ClassifyDocument for custom classifier`.
- **Request/result contract:** `Text,LanguageCode -> Entities with offsets/scores; classification -> Classes/Labels`.
- **Lifecycle:** sync or batch job per operation.
- **Billing units to verify:** text units/characters; custom endpoint hours.
- **Data-zone gate:** Check regional model endpoints and S3/KMS for batch; feature and custom classifier contracts separately qualified.
- **Official references:**
  - [https://docs.aws.amazon.com/comprehend/latest/APIReference/API_DetectEntities.html](https://docs.aws.amazon.com/comprehend/latest/APIReference/API_DetectEntities.html)

## oci-genai

**Oracle Cloud** — DOCUMENTED; OCI_SIGNATURE

- **Candidate tasks:** REASON, TEXT, EMBED.
- **Endpoint template:** `https://inference.generativeai.{region}.oci.oraclecloud.com/openai/v1`.
- **Auth:** `OCI API key/IAM session for compatible API; OCI request signing for native inference`.
- **Required registration metadata:** tenancy; compartment; user/principal; region; model or endpoint OCID; credential kind.
- **Representative operations:** `POST /chat/completions; POST /responses; native Chat/EmbedText separate API`.
- **Request/result contract:** `model,messages or input -> choices/output items and usage; native format differs`.
- **Lifecycle:** JSON/SSE; native route per model.
- **Billing units to verify:** tokens; dedicated cluster hours.
- **Data-zone gate:** Explicit OCI region, compartment, hosted family and endpoint; native signatures and key lifecycle distinct.
- **Official references:**
  - [https://docs.oracle.com/en-us/iaas/Content/generative-ai/openai-compatible-api.htm](https://docs.oracle.com/en-us/iaas/Content/generative-ai/openai-compatible-api.htm)
  - [https://docs.oracle.com/en-us/iaas/Content/generative-ai/chat-completions-api.htm](https://docs.oracle.com/en-us/iaas/Content/generative-ai/chat-completions-api.htm)

## oci-speech

**Oracle Cloud** — DOCUMENTED; OCI_SIGNATURE

- **Candidate tasks:** TRANSCRIBE.
- **Endpoint template:** `https://{OCI Speech regional endpoint from API reference}`.
- **Auth:** `OCI HTTP signature or authorized instance/resource principal`.
- **Required registration metadata:** tenancy; compartment; region; input/output Object Storage; speech model.
- **Representative operations:** `CreateTranscriptionJob; GetTranscriptionJob; DeleteTranscriptionJob (resolve current REST path from API schema)`.
- **Request/result contract:** `inputLocation,outputLocation,model/language -> job id,status; collect text from approved bucket`.
- **Lifecycle:** asynchronous jobs.
- **Billing units to verify:** audio duration and storage.
- **Data-zone gate:** Resolve registered regional API host and object storage/KMS; no guessed REST path.
- **Official references:**
  - [https://docs.oracle.com/iaas/Content/speech/using/create-trans-job.htm](https://docs.oracle.com/iaas/Content/speech/using/create-trans-job.htm)
  - [https://docs.oracle.com/en-us/iaas/api/](https://docs.oracle.com/en-us/iaas/api/)

## oci-docvision

**Oracle Cloud** — DOCUMENTED; OCI_SIGNATURE

- **Candidate tasks:** OCR, DOCUMENT_EXTRACT, VISION.
- **Endpoint template:** `https://{OCI Document/Vision regional endpoint from API reference}`.
- **Auth:** `OCI HTTP signature/instance principal`.
- **Required registration metadata:** tenancy; compartment; region; feature/pretrained/custom model; object storage.
- **Representative operations:** `AnalyzeDocument or CreateProcessorJob/GetProcessorJob; Vision AnalyzeImage/CreateImageJob (verify operation schema)`.
- **Request/result contract:** `document/image inline or object location and features -> structured result or jobId then output`.
- **Lifecycle:** sync/async.
- **Billing units to verify:** pages/images/features; object storage.
- **Data-zone gate:** Separate Document Understanding and Vision resource hosts in actual registrations; no arbitrary URLs.
- **Official references:**
  - [https://docs.oracle.com/en-us/iaas/Content/document-understanding/using/api_models.htm](https://docs.oracle.com/en-us/iaas/Content/document-understanding/using/api_models.htm)
  - [https://docs.oracle.com/en-us/iaas/api/](https://docs.oracle.com/en-us/iaas/api/)

## oci-language

**Oracle Cloud** — DOCUMENTED; OCI_SIGNATURE

- **Candidate tasks:** TRANSLATE, CLASSIFY, ENTITY_EXTRACT.
- **Endpoint template:** `https://{OCI Language regional endpoint from API reference}`.
- **Auth:** `OCI HTTP signature/instance principal`.
- **Required registration metadata:** tenancy; compartment; region; model endpoint; source/target languages.
- **Representative operations:** `BatchLanguageTranslation; entity/classification operation contracts from Language API`.
- **Request/result contract:** `documents with keys/text/language and target language -> translated documents/results`.
- **Lifecycle:** sync batch request; async document job separate.
- **Billing units to verify:** text characters/units.
- **Data-zone gate:** Verify service/location and storage before processing.
- **Official references:**
  - [https://docs.oracle.com/en-us/iaas/Content/language/using/translate-text.htm](https://docs.oracle.com/en-us/iaas/Content/language/using/translate-text.htm)
  - [https://docs.oracle.com/en-us/iaas/api/](https://docs.oracle.com/en-us/iaas/api/)

## ibm-watsonx

**IBM** — DOCUMENTED; IAM_HTTP

- **Candidate tasks:** REASON, TEXT, CODE, EMBED.
- **Endpoint template:** `https://{region}.ml.cloud.ibm.com`.
- **Auth:** `Authorization: Bearer <IBM IAM access token minted from API key>`.
- **Required registration metadata:** account; project_id or space_id; region; model_id; version date.
- **Representative operations:** `POST /ml/v1/text/generation?version={date}; /ml/v1/text/chat; /ml/v1/text/embeddings`.
- **Request/result contract:** `model_id,project_id/space_id,input/messages/inputs -> results or choices/embedding,counts`.
- **Lifecycle:** JSON/SSE where supported.
- **Billing units to verify:** tokens/resource units; deployment capacity.
- **Data-zone gate:** Check IAM token endpoint, regional instance and foundation-model processing agreement.
- **Official references:**
  - [https://cloud.ibm.com/docs/apis/watsonx-ai](https://cloud.ibm.com/docs/apis/watsonx-ai)

## ibm-speech

**IBM** — DOCUMENTED; IAM_HTTP

- **Candidate tasks:** TRANSCRIBE, TTS.
- **Endpoint template:** `https://{speech-service-instance-url}`.
- **Auth:** `Authorization: Bearer <IBM IAM token>; API-key Basic only in supported flows`.
- **Required registration metadata:** service instance URL; region; API key; model/voice; content type.
- **Representative operations:** `POST /v1/recognize; POST /v1/synthesize; GET /v1/voices on TTS instance`.
- **Request/result contract:** `audio bytes and model settings -> results[].alternatives; text JSON/SSML -> binary`.
- **Lifecycle:** sync; WS where supported.
- **Billing units to verify:** audio minutes; characters.
- **Data-zone gate:** STT and TTS instances separate; qualify data logging/retention and location.
- **Official references:**
  - [https://cloud.ibm.com/docs/apis/speech-to-text?locale=en](https://cloud.ibm.com/docs/apis/speech-to-text?locale=en)
  - [https://cloud.ibm.com/docs/text-to-speech?topic=text-to-speech-usingHTTP](https://cloud.ibm.com/docs/text-to-speech?topic=text-to-speech-usingHTTP)

## alibaba-modelstudio

**Alibaba Cloud** — DOCUMENTED; DASHSCOPE

- **Candidate tasks:** REASON, TEXT, CODE, VISION, EMBED, TRANSCRIBE, TTS, IMAGE_GENERATE, VIDEO_GENERATE.
- **Endpoint template:** `https://{WorkspaceId}.{region}.maas.aliyuncs.com`.
- **Auth:** `Authorization: Bearer <Model Studio API key>; X-DashScope-Async when documented`.
- **Required registration metadata:** workspace; region; model ID; scope; native vs compatible API.
- **Representative operations:** `POST /compatible-mode/v1/chat/completions; POST /api/v1/services/aigc/video-generation/video-synthesis; GET /api/v1/tasks/{task_id}; image/audio model-specific`.
- **Request/result contract:** `messages -> choices/usage; native model,input,parameters -> output.task_id/result; asset URLs`.
- **Lifecycle:** JSON or SSE/WS/async per operation.
- **Billing units to verify:** tokens; audio seconds/characters; images/video duration.
- **Data-zone gate:** Region and routing modes specific to workspace; no automatic model routing on restricted data.
- **Official references:**
  - [https://www.alibabacloud.com/help/en/model-studio/qwen-api-via-openai-chat-completions](https://www.alibabacloud.com/help/en/model-studio/qwen-api-via-openai-chat-completions)
  - [https://www.alibabacloud.com/help/en/model-studio/wan-video-to-video-api-reference](https://www.alibabacloud.com/help/en/model-studio/wan-video-to-video-api-reference)
  - [https://www.alibabacloud.com/help/en/model-studio/manage-asynchronous-tasks](https://www.alibabacloud.com/help/en/model-studio/manage-asynchronous-tasks)

## mistral

**Mistral AI** — DOCUMENTED; MISTRAL

- **Candidate tasks:** REASON, TEXT, CODE, EMBED, OCR, DOCUMENT_EXTRACT, TRANSCRIBE, TTS.
- **Endpoint template:** `https://api.mistral.ai/v1`.
- **Auth:** `Authorization: Bearer <key>`.
- **Required registration metadata:** workspace; exact model; endpoint/compliance tier; output language.
- **Representative operations:** `POST /chat/completions; /embeddings; /ocr; /audio/transcriptions; /audio/speech; GET /models`.
- **Request/result contract:** `JSON model,messages/input/document -> choices,data,pages; audio multipart -> text/segments; TTS response bytes`.
- **Lifecycle:** sync JSON/multipart, SSE where supported; batch jobs separate.
- **Billing units to verify:** input output tokens; pages; audio minutes; TTS characters.
- **Data-zone gate:** Establish contract/processing location and file retention; provider headquarters insufficient. api.eu.mistral.ai offers EU/EFTA locations; non-EU EFTA territories are not automatically UKEU.
- **Official references:**
  - [https://docs.mistral.ai/api](https://docs.mistral.ai/api)
  - [https://docs.mistral.ai/studio/audio/speech-to-text/transcribe-files](https://docs.mistral.ai/studio/audio/speech-to-text/transcribe-files)
  - [https://docs.mistral.ai/inference/pricing](https://docs.mistral.ai/inference/pricing)
  - [https://docs.mistral.ai/inference/regional-inference](https://docs.mistral.ai/inference/regional-inference)

## cohere

**Cohere** — DOCUMENTED; COHERE

- **Candidate tasks:** REASON, TEXT, EMBED, RERANK.
- **Endpoint template:** `https://api.cohere.com/v2`.
- **Auth:** `Authorization: Bearer <key>`.
- **Required registration metadata:** account; model; deployment platform; context and output options.
- **Representative operations:** `POST /chat; /embed; /rerank`.
- **Request/result contract:** `model,messages -> message and usage; texts,input_type,embedding_types -> embeddings; query,documents,top_n -> result indices/scores`.
- **Lifecycle:** sync/SSE where documented.
- **Billing units to verify:** tokens; rerank search units; embeddings.
- **Data-zone gate:** Separate hosted SaaS and private deployments; data custody for retrieval documents.
- **Official references:**
  - [https://docs.cohere.com/reference/rerank](https://docs.cohere.com/reference/rerank)
  - [https://docs.cohere.com/v2/docs/rag-complete-example](https://docs.cohere.com/v2/docs/rag-complete-example)

## huggingface

**Hugging Face** — DOCUMENTED; HF_ROUTER

- **Candidate tasks:** REASON, TEXT, CODE, EMBED, TRANSCRIBE, TTS, IMAGE_GENERATE, VISION, CLASSIFY.
- **Endpoint template:** `https://router.huggingface.co/v1`.
- **Auth:** `Authorization: Bearer <HF token with inference permissions>`.
- **Required registration metadata:** HF account/org; exact model; explicitly pinned provider; endpoint; permitted billing mode.
- **Representative operations:** `POST /chat/completions; GET /models; other task routes per provider-specific REST contract`.
- **Request/result contract:** `model,messages -> choices/usage; other tasks may be binary or model-specific JSON`.
- **Lifecycle:** JSON/SSE; task-specific media.
- **Billing units to verify:** tokens/images/compute by downstream supplier; HF charges.
- **Data-zone gate:** Router is a third party hop; no automatic provider selection, no unverified supplier/fallback; dedicated Inference Endpoint separately.
- **Official references:**
  - [https://huggingface.co/docs/inference-providers/index](https://huggingface.co/docs/inference-providers/index)
  - [https://huggingface.co/docs/huggingface_hub/main/guides/inference](https://huggingface.co/docs/huggingface_hub/main/guides/inference)

## openrouter

**OpenRouter** — DOCUMENTED; ROUTER

- **Candidate tasks:** REASON, TEXT, CODE, VISION, EMBED, RERANK.
- **Endpoint template:** `https://openrouter.ai/api/v1 or qualified regional host`.
- **Auth:** `Authorization: Bearer <key>`.
- **Required registration metadata:** account; business/enterprise or BYOK; explicit underlying model and endpoint; data collection controls.
- **Representative operations:** `POST /chat/completions; GET /models; other supported endpoints separately`.
- **Request/result contract:** `model,messages,provider order/allowlist and no fallback -> choices,usage; provider metadata for audit`.
- **Lifecycle:** JSON/SSE; do not assume batch or media regional.
- **Billing units to verify:** tokens; provider and routing/tool fees.
- **Data-zone gate:** EU-labelled service can include Switzerland; confirm UK/EU-only exact route and all hops. Disable automatic fallback and unqualified tools.
- **Official references:**
  - [https://openrouter.ai/docs/guides/get-started/sovereign-ai](https://openrouter.ai/docs/guides/get-started/sovereign-ai)
  - [https://openrouter.ai/business/eu/](https://openrouter.ai/business/eu/)

## groq

**Groq** — DOCUMENTED; CHAT_AUDIO

- **Candidate tasks:** REASON, TEXT, CODE, TRANSCRIBE, TTS.
- **Endpoint template:** `https://api.groq.com/openai/v1`.
- **Auth:** `Authorization: Bearer <key>`.
- **Required registration metadata:** project; model; supported language/voice; retention policy.
- **Representative operations:** `POST /chat/completions; /audio/transcriptions; /audio/speech; GET /models`.
- **Request/result contract:** `OpenAI-like JSON and multipart; output choices,usage,transcript/audio bytes`.
- **Lifecycle:** JSON/SSE or multipart/binary.
- **Billing units to verify:** tokens; audio seconds; TTS characters/tokens.
- **Data-zone gate:** Verify deployment and data lifecycle independently; not all models support every route.
- **Official references:**
  - [https://console.groq.com/docs/api-reference](https://console.groq.com/docs/api-reference)
  - [https://console.groq.com/docs/speech-to-text](https://console.groq.com/docs/speech-to-text)
  - [https://console.groq.com/docs/text-to-speech/](https://console.groq.com/docs/text-to-speech/)

## together

**Together AI** — DOCUMENTED; CHAT_MEDIA

- **Candidate tasks:** REASON, TEXT, CODE, EMBED, IMAGE_GENERATE.
- **Endpoint template:** `https://api.together.xyz/v1`.
- **Auth:** `Authorization: Bearer <key>`.
- **Required registration metadata:** account; project/deployment; model identifier; dedicated/serverless.
- **Representative operations:** `POST /chat/completions; embedding/image endpoints separately confirm current schema`.
- **Request/result contract:** `model,messages,max_tokens -> choices,usage; embeddings/image schemas separate`.
- **Lifecycle:** JSON/SSE; media per model.
- **Billing units to verify:** tokens, images or dedicated GPU hours.
- **Data-zone gate:** Qualify actual host and selected model endpoint; dedicated deployment separate custody.
- **Official references:**
  - [https://docs.together.ai/reference/chat-completions](https://docs.together.ai/reference/chat-completions)

## fireworks

**Fireworks AI** — DOCUMENTED; CHAT_AUDIO

- **Candidate tasks:** REASON, TEXT, CODE, EMBED, TRANSCRIBE.
- **Endpoint template:** `https://api.fireworks.ai/inference/v1`.
- **Auth:** `Authorization: Bearer <key>`.
- **Required registration metadata:** account; model path; deployment; region; audio endpoint if available.
- **Representative operations:** `POST /chat/completions; embeddings/audio use separate documented endpoints`.
- **Request/result contract:** `model,messages -> choices,usage; audio endpoint multipart only when verified`.
- **Lifecycle:** JSON/SSE; audio separate.
- **Billing units to verify:** tokens; audio/compute units per service.
- **Data-zone gate:** Check model deployment, separate media hosts and region; no assumption from compatibility.
- **Official references:**
  - [https://docs.fireworks.ai/api-reference/post-chatcompletions](https://docs.fireworks.ai/api-reference/post-chatcompletions)
  - [https://docs.fireworks.ai/](https://docs.fireworks.ai/)

## cerebras

**Cerebras** — DOCUMENTED; CHAT

- **Candidate tasks:** REASON, TEXT, CODE.
- **Endpoint template:** `https://api.cerebras.ai/v1`.
- **Auth:** `Authorization: Bearer <key>`.
- **Required registration metadata:** account; model; service tier.
- **Representative operations:** `POST /chat/completions; GET /models`.
- **Request/result contract:** `model,messages -> choices,usage; stream chunks`.
- **Lifecycle:** JSON/SSE.
- **Billing units to verify:** tokens or reserved capacity.
- **Data-zone gate:** Check region and deployment policy, no task capability beyond qualified model.
- **Official references:**
  - [https://inference-docs.cerebras.ai/api-reference/chat-completions](https://inference-docs.cerebras.ai/api-reference/chat-completions)

## sambanova

**SambaNova** — DOCUMENTED; CHAT

- **Candidate tasks:** REASON, TEXT, CODE.
- **Endpoint template:** `https://api.sambanova.ai/v1`.
- **Auth:** `Authorization: Bearer <key>`.
- **Required registration metadata:** account; model; cloud vs private stack.
- **Representative operations:** `POST /chat/completions; GET /models`.
- **Request/result contract:** `model,messages -> choices,usage`.
- **Lifecycle:** JSON/SSE.
- **Billing units to verify:** tokens or dedicated capacity.
- **Data-zone gate:** Private stack host is separately registered; no automatic location assumption.
- **Official references:**
  - [https://cloud.sambanova.ai/dashboard](https://cloud.sambanova.ai/dashboard)
  - [https://docs.sambanova.ai/docs/en/integrations/vscode](https://docs.sambanova.ai/docs/en/integrations/vscode)

## deepinfra

**DeepInfra** — DOCUMENTED; HOSTED_INFERENCE

- **Candidate tasks:** REASON, TEXT, CODE, EMBED, TRANSCRIBE, IMAGE_GENERATE.
- **Endpoint template:** `https://api.deepinfra.com/v1/openai`.
- **Auth:** `Authorization: Bearer <key>`.
- **Required registration metadata:** account; model; exact inference API and version.
- **Representative operations:** `POST /chat/completions; native/model-specific inference routes separate`.
- **Request/result contract:** `model,messages -> choices,usage; media endpoints require model's API page`.
- **Lifecycle:** JSON/SSE; model-dependent.
- **Billing units to verify:** tokens; media/compute by model.
- **Data-zone gate:** Verify actual host and downstream provider/model processing.
- **Official references:**
  - [https://docs.deepinfra.com/chat/overview](https://docs.deepinfra.com/chat/overview)

## nvidia-nim

**NVIDIA** — DOCUMENTED; HOSTED_INFERENCE

- **Candidate tasks:** REASON, TEXT, CODE, EMBED, RERANK, VISION.
- **Endpoint template:** `https://integrate.api.nvidia.com/v1 or approved self-hosted NIM`.
- **Auth:** `Authorization: Bearer <NVIDIA API key> for hosted; local auth separately`.
- **Required registration metadata:** hosted account or private deployment; model; NIM version; resource capacity.
- **Representative operations:** `POST /chat/completions; embedding/reranking endpoints defined by model card`.
- **Request/result contract:** `model,messages -> choices/usage; model-specific input/output formats`.
- **Lifecycle:** JSON/SSE where supported.
- **Billing units to verify:** tokens or deployed GPU capacity.
- **Data-zone gate:** Hosted service and private NIM are distinct; check telemetry/model licensing, registry pulls and data path.
- **Official references:**
  - [https://docs.api.nvidia.com/nim/reference/llm-apis](https://docs.api.nvidia.com/nim/reference/llm-apis)

## replicate

**Replicate** — DOCUMENTED; ASYNC_MODEL

- **Candidate tasks:** REASON, TEXT, TRANSCRIBE, TTS, IMAGE_GENERATE, IMAGE_EDIT, VIDEO_GENERATE.
- **Endpoint template:** `https://api.replicate.com/v1`.
- **Auth:** `Authorization: Bearer <key>`.
- **Required registration metadata:** account; model owner/name/version or deployment; approved output host.
- **Representative operations:** `POST /predictions or /models/{owner}/{name}/predictions; GET /predictions/{id}; POST /predictions/{id}/cancel`.
- **Request/result contract:** `version/input or model input -> id,status,output,metrics; output may be URL array`.
- **Lifecycle:** async polling or Prefer wait; webhooks normally disabled.
- **Billing units to verify:** per prediction, output or compute seconds (model-specific).
- **Data-zone gate:** Qualify provider/model/deployment and external input/output URLs, retention.
- **Official references:**
  - [https://replicate.com/docs/reference/http/](https://replicate.com/docs/reference/http/)
  - [https://replicate.com/docs/topics/predictions/create-a-prediction/](https://replicate.com/docs/topics/predictions/create-a-prediction/)

## fal

**fal.ai** — DOCUMENTED; ASYNC_MEDIA

- **Candidate tasks:** IMAGE_GENERATE, IMAGE_EDIT, VIDEO_GENERATE, TRANSCRIBE, TTS.
- **Endpoint template:** `https://queue.fal.run`.
- **Auth:** `Authorization: Key <key>`.
- **Required registration metadata:** account; endpoint model ID; revision; input/output storage.
- **Representative operations:** `POST /{model-id}; GET /{model-id}/requests/{id}/status; GET /{model-id}/requests/{id}; cancel per API`.
- **Request/result contract:** `model-specific JSON -> request_id/status_url/response_url; result media references`.
- **Lifecycle:** async queue/status/result; direct endpoint separately.
- **Billing units to verify:** images, video seconds, compute/per model.
- **Data-zone gate:** Pin queue and result hosts, storage and downstream models; do not follow URLs unchecked.
- **Official references:**
  - [https://fal.ai/docs/documentation/model-apis/inference/queue](https://fal.ai/docs/documentation/model-apis/inference/queue)

## baseten

**Baseten** — DOCUMENTED; HOSTED_INFERENCE

- **Candidate tasks:** REASON, TEXT, TRANSCRIBE, VISION.
- **Endpoint template:** `https://model-{model_id}.api.baseten.co`.
- **Auth:** `Authorization: Api-Key <key>`.
- **Required registration metadata:** account; model ID; deployment ID/environment; Truss schema/version.
- **Representative operations:** `POST /production/predict or /deployment/{deployment_id}/predict per deployed model URL`.
- **Request/result contract:** `custom JSON request and response contract; validate schema from deployment`.
- **Lifecycle:** sync or streaming/model-specific async.
- **Billing units to verify:** deployment GPU/CPU seconds; reserved capacity.
- **Data-zone gate:** User deployment region, worker and autoscaling, logging and artifact storage.
- **Official references:**
  - [https://docs.baseten.co/inference/calling-your-model](https://docs.baseten.co/inference/calling-your-model)

## novita

**Novita AI** — DOCUMENTED; HOSTED_INFERENCE

- **Candidate tasks:** REASON, TEXT, IMAGE_GENERATE.
- **Endpoint template:** `https://api.novita.ai/openai/v1 ; https://api.novita.ai/v3`.
- **Auth:** `Authorization: Bearer <key>`.
- **Required registration metadata:** account; model; LLM vs media endpoint.
- **Representative operations:** `POST /chat/completions on OpenAI host; POST /async/glm-image on media base; task result per API`.
- **Request/result contract:** `messages -> choices/usage; model-specific image config -> task_id, poll result`.
- **Lifecycle:** sync/SSE or async media.
- **Billing units to verify:** tokens; images/compute units.
- **Data-zone gate:** Separate media and LLM custody, regional deployment and result host.
- **Official references:**
  - [https://blogs.novita.ai/typingmind-novita-ai-integration/](https://blogs.novita.ai/typingmind-novita-ai-integration/)
  - [https://novita.ai/docs/api-reference/model-apis-glm-image](https://novita.ai/docs/api-reference/model-apis-glm-image)

## nebius

**Nebius** — DOCUMENTED; HOSTED_INFERENCE

- **Candidate tasks:** REASON, TEXT, EMBED, IMAGE_GENERATE.
- **Endpoint template:** `https://api.tokenfactory.nebius.com/v1`.
- **Auth:** `Authorization: Bearer <key>`.
- **Required registration metadata:** Token Factory account; model; project; service tier.
- **Representative operations:** `POST /chat/completions; other operations verify endpoint and model`.
- **Request/result contract:** `OpenAI-compatible messages -> choices/usage; batch per separate API`.
- **Lifecycle:** JSON/SSE; batch separate.
- **Billing units to verify:** tokens, reserved throughput or model-specific units.
- **Data-zone gate:** Verify exact processing region, batch files and any external storage.
- **Official references:**
  - [https://docs.tokenfactory.nebius.com/quickstart](https://docs.tokenfactory.nebius.com/quickstart)
  - [https://docs.tokenfactory.nebius.com/data-lab/batch-inference](https://docs.tokenfactory.nebius.com/data-lab/batch-inference)

## featherless

**Featherless AI** — DOCUMENTED; HOSTED_INFERENCE

- **Candidate tasks:** REASON, TEXT, CODE.
- **Endpoint template:** `https://api.featherless.ai/v1`.
- **Auth:** `Authorization: Bearer <key>`.
- **Required registration metadata:** account plan; exact model; tier/concurrency.
- **Representative operations:** `POST /chat/completions; GET /models; GET /plan`.
- **Request/result contract:** `model,messages -> choices/usage; plan and model metadata`.
- **Lifecycle:** JSON/SSE.
- **Billing units to verify:** subscription limits/concurrency or current tariff.
- **Data-zone gate:** Documentation of no logs does not establish location. Verify actual operator and processing.
- **Official references:**
  - [https://featherless.ai/docs/completions](https://featherless.ai/docs/completions)
  - [https://featherless.ai/docs/api-overview-and-common-options](https://featherless.ai/docs/api-overview-and-common-options)
  - [https://featherless.ai/docs/api-reference-models](https://featherless.ai/docs/api-reference-models)

## ovhcloud

**OVHcloud** — DOCUMENTED; HOSTED_INFERENCE

- **Candidate tasks:** REASON, TEXT, EMBED.
- **Endpoint template:** `https://oai.endpoints.kepler.ai.cloud.ovh.net/v1`.
- **Auth:** `Authorization: Bearer <AI Endpoints access token>`.
- **Required registration metadata:** Public Cloud project; exact model; region/cluster; access token.
- **Representative operations:** `POST /chat/completions; POST /responses (compatible models); other endpoints per catalogue`.
- **Request/result contract:** `model,messages/input -> choices/output,usage`.
- **Lifecycle:** JSON/SSE.
- **Billing units to verify:** tokens; model-specific compute.
- **Data-zone gate:** Verify actual cluster and regional data custody; endpoint name not sufficient.
- **Official references:**
  - [https://docs.ovhcloud.com/en/guides/public-cloud/ai-machine-learning/ai-endpoints-responses-api](https://docs.ovhcloud.com/en/guides/public-cloud/ai-machine-learning/ai-endpoints-responses-api)
  - [https://docs.ovhcloud.com/en/guides/public-cloud/ai-machine-learning/ai-endpoints-function-calling](https://docs.ovhcloud.com/en/guides/public-cloud/ai-machine-learning/ai-endpoints-function-calling)

## scaleway

**Scaleway** — DOCUMENTED; HOSTED_INFERENCE

- **Candidate tasks:** REASON, TEXT, EMBED.
- **Endpoint template:** `https://api.scaleway.ai/v1`.
- **Auth:** `Authorization: Bearer <secret API key>`.
- **Required registration metadata:** organization/project; model; service region and scope.
- **Representative operations:** `POST /chat/completions; embeddings separately verify current schema`.
- **Request/result contract:** `model,messages -> choices and usage`.
- **Lifecycle:** JSON/SSE.
- **Billing units to verify:** tokens or compute.
- **Data-zone gate:** Qualify actual model provider, location and any add-ons.
- **Official references:**
  - [https://www.scaleway.com/en/docs/generative-apis/api-cli/using-chat-api/](https://www.scaleway.com/en/docs/generative-apis/api-cli/using-chat-api/)

## nscale

**Nscale** — DOCUMENTED; HOSTED_INFERENCE

- **Candidate tasks:** REASON, TEXT, IMAGE_GENERATE.
- **Endpoint template:** `https://inference.api.nscale.com/v1`.
- **Auth:** `Authorization: Bearer <token>`.
- **Required registration metadata:** account; model/deployment; region; endpoint; API product.
- **Representative operations:** `POST /chat/completions; media operation needs separate reference and qualification`.
- **Request/result contract:** `model,messages,stream -> choices,usage; partial completion or stream error possible`.
- **Lifecycle:** JSON/SSE; handle missing terminal marker on error.
- **Billing units to verify:** tokens or GPU capacity per product; verify tariff.
- **Data-zone gate:** Shared API does not prove accelerator location; pin deployment, model, processing, logs, volumes and fallback.
- **Official references:**
  - [https://docs.nscale.com/api-reference/inference/create-a-chat-completion](https://docs.nscale.com/api-reference/inference/create-a-chat-completion)

## wavespeed

**WaveSpeed** — DOCUMENTED; ASYNC_MEDIA

- **Candidate tasks:** IMAGE_GENERATE, VIDEO_GENERATE.
- **Endpoint template:** `https://api.wavespeed.ai/api/v3`.
- **Auth:** `Authorization: Bearer <key>`.
- **Required registration metadata:** account; model endpoint; output specs.
- **Representative operations:** `POST /predictions or provider catalogue model-specific submit; GET /predictions/{task-id}/result`.
- **Request/result contract:** `model-specific input -> task-id; status and output URLs`.
- **Lifecycle:** async polling; no callback unless separately qualified.
- **Billing units to verify:** per generation, media duration or model tariff.
- **Data-zone gate:** Pin input/output asset hosts and provider's actual compute region.
- **Official references:**
  - [https://wavespeed.ai/docs/predictions-api](https://wavespeed.ai/docs/predictions-api)
  - [https://wavespeed.ai/docs/get-result](https://wavespeed.ai/docs/get-result)

## publicai

**PublicAI** — DOCUMENTED; HOSTED_INFERENCE

- **Candidate tasks:** REASON, TEXT.
- **Endpoint template:** `https://api.publicai.co/v1`.
- **Auth:** `Authorization: Bearer <key>`.
- **Required registration metadata:** account; gateway; pinned model and underlying provider; deployment evidence.
- **Representative operations:** `GET /models; POST /chat/completions`.
- **Request/result contract:** `model,messages -> choices[],usage`.
- **Lifecycle:** JSON/SSE according to selected model.
- **Billing units to verify:** tokens or service plan; verify tariff.
- **Data-zone gate:** Worldwide inference partners and gateway failover: restricted payload excluded until all underlying hops pinned and individually qualified.
- **Official references:**
  - [https://platform.publicai.co/api/~endpoints](https://platform.publicai.co/api/~endpoints)
  - [https://platform.publicai.co/api/~schemas](https://platform.publicai.co/api/~schemas)
  - [https://platform.publicai.co/inference-partners-faq](https://platform.publicai.co/inference-partners-faq)

## zai

**Z.ai** — DOCUMENTED; CHAT

- **Candidate tasks:** REASON, TEXT, CODE, VISION.
- **Endpoint template:** `https://api.z.ai/api/paas/v4`.
- **Auth:** `Authorization: Bearer <key>`.
- **Required registration metadata:** account; model; API product; rate tier.
- **Representative operations:** `POST /chat/completions`.
- **Request/result contract:** `model,messages -> choices,usage; SSE when stream true`.
- **Lifecycle:** JSON/SSE.
- **Billing units to verify:** tokens.
- **Data-zone gate:** Check dedicated/coding plans and actual underlying processing, no presumption about region.
- **Official references:**
  - [https://docs.z.ai/api-reference/llm/chat-completion](https://docs.z.ai/api-reference/llm/chat-completion)

## deepgram

**Deepgram** — DOCUMENTED; SPEECH_HTTP

- **Candidate tasks:** TRANSCRIBE, REALTIME_TRANSCRIBE, TTS.
- **Endpoint template:** `https://api.deepgram.com/v1 or https://api.eu.deepgram.com/v1`.
- **Auth:** `Authorization: Token <key> or authorized bearer token flow`.
- **Required registration metadata:** project; region-specific endpoint if offered; model; language; diarization/features.
- **Representative operations:** `POST /listen?model={model}; WSS /listen for streaming; POST /speak for supported TTS`.
- **Request/result contract:** `audio binary or JSON url -> results.channels[].alternatives words/transcript; streaming events; TTS text -> bytes`.
- **Lifecycle:** sync or websocket; callbacks default off.
- **Billing units to verify:** audio duration/channels; TTS characters.
- **Data-zone gate:** Verify regional host and processing/storage; don't leak audio via URL or unqualified callback. Global endpoint has no residency guarantee; regional host AND mip_opt_out=true required for full in-region guarantee per provider. EU excludes Whisper; recheck model/feature coverage.
- **Official references:**
  - [https://developers.deepgram.com/reference/speech-to-text/listen-pre-recorded](https://developers.deepgram.com/reference/speech-to-text/listen-pre-recorded)
  - [https://developers.deepgram.com/reference/speech-to-text/listen-streaming](https://developers.deepgram.com/reference/speech-to-text/listen-streaming)
  - [https://developers.deepgram.com/trust-security/your-data](https://developers.deepgram.com/trust-security/your-data)

## assemblyai

**AssemblyAI** — DOCUMENTED; ASYNC_SPEECH

- **Candidate tasks:** TRANSCRIBE, REALTIME_TRANSCRIBE.
- **Endpoint template:** `https://api.assemblyai.com/v2 or https://api.eu.assemblyai.com/v2`.
- **Auth:** `Authorization: <API key> (not assumed Bearer)`.
- **Required registration metadata:** account; model; locale; speaker labels; storage region.
- **Representative operations:** `POST /upload; POST /transcript; GET /transcript/{id}; DELETE /transcript/{id} per API`.
- **Request/result contract:** `audio bytes -> upload_url; audio_url and options -> id,status; completed -> text,words,utterances`.
- **Lifecycle:** upload/submit/poll/delete; realtime separate.
- **Billing units to verify:** audio duration; additional features.
- **Data-zone gate:** EU pre-recorded endpoint documented; separately verify streaming, model coverage, upload, provider storage, generated transcript and deletion.
- **Official references:**
  - [https://www.assemblyai.com/docs/pre-recorded-audio/check-transcript-status](https://www.assemblyai.com/docs/pre-recorded-audio/check-transcript-status)
  - [https://www.assemblyai.com/docs/pre-recorded-audio/label-speakers](https://www.assemblyai.com/docs/pre-recorded-audio/label-speakers)
  - [https://www.assemblyai.com/docs/pre-recorded-audio/select-the-region](https://www.assemblyai.com/docs/pre-recorded-audio/select-the-region)

## elevenlabs

**ElevenLabs** — DOCUMENTED; SPEECH_HTTP

- **Candidate tasks:** TRANSCRIBE, TTS, DUB, SOUND_GENERATE, MUSIC_GENERATE.
- **Endpoint template:** `https://api.elevenlabs.io/v1`.
- **Auth:** `xi-api-key: <key>`.
- **Required registration metadata:** workspace; model; voice ID and consent; plan; output format.
- **Representative operations:** `POST /speech-to-text; POST /text-to-speech/{voice_id}; dubbing/sound-effects/music routes from exact product reference`.
- **Request/result contract:** `multipart file,model_id -> text,words,speaker tags; TTS JSON text,model_id -> binary; dub -> project/job`.
- **Lifecycle:** sync/stream, dubbing async.
- **Billing units to verify:** audio minutes, text characters, credits or music seconds.
- **Data-zone gate:** Check retention/logging and processing per product, voice authorisation, separate media assets/jobs.
- **Official references:**
  - [https://elevenlabs.io/docs/api-reference/speech-to-text/convert](https://elevenlabs.io/docs/api-reference/speech-to-text/convert)
  - [https://elevenlabs.io/docs/api-reference](https://elevenlabs.io/docs/api-reference)

## luma

**Luma AI** — DOCUMENTED; ASYNC_MEDIA

- **Candidate tasks:** IMAGE_GENERATE, VIDEO_GENERATE.
- **Endpoint template:** `https://api.lumalabs.ai/dream-machine/v1`.
- **Auth:** `Authorization: Bearer <key>`.
- **Required registration metadata:** account; exact API family (legacy Dream Machine vs current Luma Agents); model; media parameters.
- **Representative operations:** `POST /generations/image; POST /generations (video documented legacy); GET /generations/{id}`.
- **Request/result contract:** `prompt,model,aspect_ratio and references -> id,state,assets; collect output URLs`.
- **Lifecycle:** async polling; legacy API compatibility must be rechecked.
- **Billing units to verify:** images or video seconds/credits per model.
- **Data-zone gate:** Current Luma guidance points to Agents API; do not assume legacy routes enabled. CDN assets and region separately qualify.
- **Official references:**
  - [https://docs.lumalabs.ai/docs/api](https://docs.lumalabs.ai/docs/api)
  - [https://docs.lumalabs.ai/docs/image-generation](https://docs.lumalabs.ai/docs/image-generation)
  - [https://docs.lumalabs.ai/docs/video-generation](https://docs.lumalabs.ai/docs/video-generation)

## runway

**Runway** — DOCUMENTED; ASYNC_MEDIA

- **Candidate tasks:** IMAGE_GENERATE, VIDEO_GENERATE.
- **Endpoint template:** `https://api.dev.runwayml.com/v1`.
- **Auth:** `Authorization: Bearer <key>; X-Runway-Version pinned from API reference`.
- **Required registration metadata:** organization/workspace; model; version; output dimensions/duration.
- **Representative operations:** `POST /image_to_video; /text_to_image or other current operation per reference; GET /tasks/{id}; DELETE /tasks/{id} where supported`.
- **Request/result contract:** `model,promptText,promptImage,ratio,duration -> id; task status and output URLs`.
- **Lifecycle:** async tasks poll and collect.
- **Billing units to verify:** credits per generated image/video second/model.
- **Data-zone gate:** Check product version and result URL custody, input reference licences and storage.
- **Official references:**
  - [https://docs.dev.runwayml.com/api/](https://docs.dev.runwayml.com/api/)
  - [https://docs.dev.runwayml.com/assets/inputs/](https://docs.dev.runwayml.com/assets/inputs/)

## bfl

**Black Forest Labs** — DOCUMENTED; ASYNC_MEDIA

- **Candidate tasks:** IMAGE_GENERATE, IMAGE_EDIT.
- **Endpoint template:** `https://api.bfl.ai/v1`.
- **Auth:** `x-key: <key>`.
- **Required registration metadata:** account; FLUX model route; region-specific service if offered.
- **Representative operations:** `POST /{model-route}; GET /get_result?id={id} or verified polling_url`.
- **Request/result contract:** `prompt,width,height,input_image where supported -> id,polling_url; status,result.sample`.
- **Lifecycle:** async polling; result URL short-lived.
- **Billing units to verify:** images/pixels/credits per model.
- **Data-zone gate:** Actual model route verified per generation/edit; poll URL and output host require allowlist.
- **Official references:**
  - [https://docs.bfl.ai/api-reference/utility/get-result](https://docs.bfl.ai/api-reference/utility/get-result)

## stability

**Stability AI** — DOCUMENTED; MEDIA_HTTP

- **Candidate tasks:** IMAGE_GENERATE, IMAGE_EDIT.
- **Endpoint template:** `https://api.stability.ai/v2beta`.
- **Auth:** `Authorization: Bearer <key>`.
- **Required registration metadata:** account; model/engine/route; output format.
- **Representative operations:** `POST /stable-image/generate/core; edit routes per API`.
- **Request/result contract:** `multipart prompt,output_format,model-specific image -> image bytes or JSON/base64; async where documented`.
- **Lifecycle:** sync media; async other products.
- **Billing units to verify:** credits by operation/model; current published rate must be fetched.
- **Data-zone gate:** Prove hosted processing and output facilities; don't infer region.
- **Official references:**
  - [https://platform.stability.ai/docs/api-reference/](https://platform.stability.ai/docs/api-reference/)
  - [https://platform.stability.ai/pricing](https://platform.stability.ai/pricing)

## perplexity

**Perplexity** — DOCUMENTED; SEARCH_HTTP

- **Candidate tasks:** SEARCH, REASON, TEXT.
- **Endpoint template:** `https://api.perplexity.ai`.
- **Auth:** `Authorization: Bearer <key>`.
- **Required registration metadata:** project; API type; pinned model/provider; approved tools and search.
- **Representative operations:** `POST /search; POST /v1/agent (alias /v1/responses); GET /v1/models`.
- **Request/result contract:** `search query,max_results -> results[] title,url,snippet; agent model,input -> response status,output[],usage`.
- **Lifecycle:** JSON; agent SSE where supported.
- **Billing units to verify:** requests; tokens; search/context tool charges.
- **Data-zone gate:** Do not hardcode retired Sonar path. Automatic model selection, search/tool egress and all underlying providers require qualification; disable unapproved tools.
- **Official references:**
  - [https://docs.perplexity.ai/docs/agent-api/quickstart](https://docs.perplexity.ai/docs/agent-api/quickstart)
  - [https://docs.perplexity.ai/docs/agent-api/openai-compatibility](https://docs.perplexity.ai/docs/agent-api/openai-compatibility)
  - [https://docs.perplexity.ai/docs/search/quickstart](https://docs.perplexity.ai/docs/search/quickstart)

## tavily

**Tavily** — DOCUMENTED; SEARCH_HTTP

- **Candidate tasks:** SEARCH, WEB_EXTRACT.
- **Endpoint template:** `https://api.tavily.com`.
- **Auth:** `Authorization: Bearer <key>`.
- **Required registration metadata:** project; endpoint search/extract; depth; budget.
- **Representative operations:** `POST /search; POST /extract per API`.
- **Request/result contract:** `query,search_depth,max_results -> results,url,content,score; extract input URLs -> extracted text`.
- **Lifecycle:** sync; crawl separate.
- **Billing units to verify:** credits per search/extract and mode.
- **Data-zone gate:** Search sends query externally; strip private text; query and web extraction hosts are distinct data paths.
- **Official references:**
  - [https://docs.tavily.com/documentation/api-reference/endpoint/search](https://docs.tavily.com/documentation/api-reference/endpoint/search)

## brave

**Brave Search** — DOCUMENTED; SEARCH_HTTP

- **Candidate tasks:** SEARCH.
- **Endpoint template:** `https://api.search.brave.com/res/v1`.
- **Auth:** `X-Subscription-Token: <key>`.
- **Required registration metadata:** account; plan; endpoint; search parameters.
- **Representative operations:** `GET /web/search?q={query}; context/news/image/video routes separately`.
- **Request/result contract:** `query parameters -> web.results and other result types`.
- **Lifecycle:** sync JSON.
- **Billing units to verify:** requests and API tier.
- **Data-zone gate:** Assess query sensitivity; no private identifiers; verify logging/caching.
- **Official references:**
  - [https://api-dashboard.search.brave.com/documentation/services/web-search](https://api-dashboard.search.brave.com/documentation/services/web-search)
  - [https://api-dashboard.search.brave.com/documentation/quickstart](https://api-dashboard.search.brave.com/documentation/quickstart)

## exa

**Exa** — DOCUMENTED; SEARCH_HTTP

- **Candidate tasks:** SEARCH, WEB_EXTRACT.
- **Endpoint template:** `https://api.exa.ai`.
- **Auth:** `x-api-key: <key>`.
- **Required registration metadata:** account; search mode; content retrieval settings.
- **Representative operations:** `POST /search; POST /contents`.
- **Request/result contract:** `query,type,numResults,contents -> results[].url,text,highlights; contents fetch by ID/URL`.
- **Lifecycle:** sync; agent/batch separate.
- **Billing units to verify:** search requests and content retrieval units.
- **Data-zone gate:** Query, follow-on crawling and results processing require separate evidence.
- **Official references:**
  - [https://exa.ai/docs/reference/search](https://exa.ai/docs/reference/search)

## deepl

**DeepL** — DOCUMENTED; DOCUMENT_HTTP

- **Candidate tasks:** TRANSLATE.
- **Endpoint template:** `https://api.deepl.com/v2 or https://api-free.deepl.com/v2`.
- **Auth:** `Authorization: DeepL-Auth-Key <key>`.
- **Required registration metadata:** paid/free plan; target language; glossary/model; retention terms.
- **Representative operations:** `POST /translate; POST /document; GET or POST document status/result per reference; GET /usage`.
- **Request/result contract:** `text[],target_lang -> translations[].text,billed_characters where supported; document -> document_id/document_key and result`.
- **Lifecycle:** sync text, async documents.
- **Billing units to verify:** characters; document minimum charges.
- **Data-zone gate:** Different free/pro or enterprise terms; document upload/output retention and contractual location.
- **Official references:**
  - [https://developers.deepl.com/api-reference/translate/request-translation](https://developers.deepl.com/api-reference/translate/request-translation)

## voyage

**Voyage AI** — DOCUMENTED; VECTOR_HTTP

- **Candidate tasks:** EMBED, RERANK.
- **Endpoint template:** `https://api.voyageai.com/v1`.
- **Auth:** `Authorization: Bearer <key>`.
- **Required registration metadata:** account; model; input type; dimension; provider host if via Azure.
- **Representative operations:** `POST /embeddings; POST /rerank`.
- **Request/result contract:** `input[],model,input_type -> data[].embedding; query,documents,model -> data[].index/relevance_score`.
- **Lifecycle:** sync; batch separate.
- **Billing units to verify:** tokens; rerank documents/tokens.
- **Data-zone gate:** Vectors are derived data still in zone; pin hosting and retrieval corpus restrictions.
- **Official references:**
  - [https://docs.voyageai.com/reference/embeddings-api](https://docs.voyageai.com/reference/embeddings-api)
  - [https://docs.voyageai.com/reference/reranker-api](https://docs.voyageai.com/reference/reranker-api)

## jina

**Jina AI** — DOCUMENTED; VECTOR_HTTP

- **Candidate tasks:** EMBED, RERANK, WEB_EXTRACT.
- **Endpoint template:** `https://api.jina.ai/v1 ; https://r.jina.ai`.
- **Auth:** `Authorization: Bearer <key>`.
- **Required registration metadata:** account; model; task mode; endpoint; target source allowlist.
- **Representative operations:** `POST /embeddings; POST /rerank; Reader URL path via approved target`.
- **Request/result contract:** `model,input -> embeddings; model,query,documents -> ranked indices; reader -> extracted text`.
- **Lifecycle:** sync.
- **Billing units to verify:** input/output tokens according to product.
- **Data-zone gate:** Reader proxy accesses external target; never supply secrets in URLs; embedding/vector residency separately.
- **Official references:**
  - [https://jina.ai/embeddings/](https://jina.ai/embeddings/)
  - [https://jina.ai/reranker/](https://jina.ai/reranker/)
  - [https://jina.ai/reader/](https://jina.ai/reader/)

## mathpix

**Mathpix** — DOCUMENTED; DOCUMENT_HTTP

- **Candidate tasks:** OCR, DOCUMENT_EXTRACT.
- **Endpoint template:** `https://api.mathpix.com/v3 or https://eu.api.mathpix.com/v3 if eligible`.
- **Auth:** `app_id: <id>; app_key: <secret>`.
- **Required registration metadata:** application; regional host; OCR or PDF contract; plan.
- **Representative operations:** `POST /text; POST /pdf; GET /pdf/{pdf_id}; result format routes per API`.
- **Request/result contract:** `image src/base64 or PDF multipart -> text/LaTeX or pdf_id; poll status, collect conversion`.
- **Lifecycle:** sync image; async PDF.
- **Billing units to verify:** images/pages/document units.
- **Data-zone gate:** EU endpoint documented but check feature parity, data retention, logs, support, conversion output and corpus.
- **Official references:**
  - [https://docs.mathpix.com/reference/authentication](https://docs.mathpix.com/reference/authentication)
  - [https://docs.mathpix.com/reference/post-v3-pdf](https://docs.mathpix.com/reference/post-v3-pdf)
  - [https://docs.mathpix.com/concepts/eu-data-residency](https://docs.mathpix.com/concepts/eu-data-residency)

## mindee

**Mindee** — DOCUMENTED; ASYNC_DOCUMENT

- **Candidate tasks:** OCR, DOCUMENT_EXTRACT.
- **Endpoint template:** `https://api-v2.mindee.net/v2`.
- **Auth:** `organization API key in Authorization header; confirm exact V2 header format with manual integration docs`.
- **Required registration metadata:** account; model UUID; schema/version; optional OCR; webhook setting.
- **Representative operations:** `POST /inferences/enqueue; GET /inferences/{inference_id}; exact queue polling contract from V2 API`.
- **Request/result contract:** `multipart file or approved URL,model ID -> job/inference identifiers; field results and raw text`.
- **Lifecycle:** async poll; webhooks disabled by default.
- **Billing units to verify:** pages/document/credits and optional features.
- **Data-zone gate:** Document region and retention evidence required; do not mix v1/v2; no URL by default.
- **Official references:**
  - [https://docs.mindee.com/integrations/api-overview](https://docs.mindee.com/integrations/api-overview)
  - [https://docs.mindee.com/extraction-models/optional-features/raw-text-full-ocr](https://docs.mindee.com/extraction-models/optional-features/raw-text-full-ocr)
  - [https://docs.mindee.com/integrations/api-keys](https://docs.mindee.com/integrations/api-keys)

## cartesia

**Cartesia** — DOCUMENTED; SPEECH_HTTP

- **Candidate tasks:** TTS, TRANSCRIBE, REALTIME_TRANSCRIBE.
- **Endpoint template:** `https://api.cartesia.ai`.
- **Auth:** `Authorization: Bearer <key> or version-specific X-API-Key; Cartesia-Version pinned`.
- **Required registration metadata:** account; model; voice ID; API version; permission and consent.
- **Representative operations:** `POST /tts/bytes; SSE/WS TTS and batch/realtime STT from corresponding version`.
- **Request/result contract:** `model_id,transcript,voice,output_format -> binary audio; STT file/stream -> transcript events`.
- **Lifecycle:** sync byte/SSE/WS.
- **Billing units to verify:** characters/credits or audio seconds.
- **Data-zone gate:** Voice consent and assets/processing location; establish current API auth/version per operation.
- **Official references:**
  - [https://docs.cartesia.ai/api-reference/tts/bytes](https://docs.cartesia.ai/api-reference/tts/bytes)

## speechmatics

**Speechmatics** — DOCUMENTED; ASYNC_SPEECH

- **Candidate tasks:** TRANSCRIBE, REALTIME_TRANSCRIBE.
- **Endpoint template:** `https://eu1.asr.api.speechmatics.com/v2 (documented EU batch host)`.
- **Auth:** `Authorization: Bearer <key or scoped temporary JWT>`.
- **Required registration metadata:** account; job region; language/config; deployment (SaaS/on-prem).
- **Representative operations:** `POST /jobs; GET /jobs/{id}; GET /jobs/{id}/transcript; DELETE /jobs/{id} per reference; realtime WS separately`.
- **Request/result contract:** `multipart data_file + config JSON -> id; status; transcript JSON/text/SRT`.
- **Lifecycle:** batch polling; realtime WS; private container distinct.
- **Billing units to verify:** audio duration; product tier.
- **Data-zone gate:** EU hostname evidence not complete assurance; verify processing/storage/logs/support and on-prem telemetry.
- **Official references:**
  - [https://docs.speechmatics.com/api-ref/batch/create-a-new-job](https://docs.speechmatics.com/api-ref/batch/create-a-new-job)
  - [https://docs.speechmatics.com/get-started/authentication](https://docs.speechmatics.com/get-started/authentication)
  - [https://docs.speechmatics.com/deployments](https://docs.speechmatics.com/deployments)

## modal

**Modal** — DOCUMENTED; CUSTOM_JOB

- **Candidate tasks:** CUSTOM_COMPUTE.
- **Endpoint template:** `https://{approved-deployed-function-host}`.
- **Auth:** `Modal-Key and Modal-Secret proxy token or supported combined Bearer; not general Modal API credentials`.
- **Required registration metadata:** workspace; deployed function; version/hash; region; GPU/CPU/memory; proxy token.
- **Representative operations:** `user-defined HTTPS endpoint, exact manifest schema; poll if job contract provides`.
- **Request/result contract:** `request schema from signed deployment; result artifact IDs/bytes from application contract`.
- **Lifecycle:** sync HTTP or service-specific job API.
- **Billing units to verify:** GPU/CPU seconds, memory, storage and data transfer.
- **Data-zone gate:** Verify worker accelerator location, volumes, image pulls and logs; no arbitrary code injection or arbitrary endpoint registration.
- **Official references:**
  - [https://modal.com/docs/guide/webhooks](https://modal.com/docs/guide/webhooks)
  - [https://modal.com/docs/guide/webhook-proxy-auth](https://modal.com/docs/guide/webhook-proxy-auth)

## runpod

**RunPod** — DOCUMENTED; CUSTOM_JOB

- **Candidate tasks:** CUSTOM_COMPUTE.
- **Endpoint template:** `https://api.runpod.ai/v2/{endpoint_id}`.
- **Auth:** `Authorization: Bearer <key>`.
- **Required registration metadata:** account; endpoint ID; worker image hash; region; input schema and GPU constraints.
- **Representative operations:** `POST /run; POST /runsync; GET /status/{id}; POST /cancel/{id}`.
- **Request/result contract:** `input JSON -> id,status/output; poll status and collect result`.
- **Lifecycle:** sync or async.
- **Billing units to verify:** GPU worker seconds/active time; storage/bandwidth.
- **Data-zone gate:** Endpoint ID may schedule workers dynamically; approve placement and all volumes, logs and result stores.
- **Official references:**
  - [https://docs.runpod.io/serverless/endpoints/send-requests](https://docs.runpod.io/serverless/endpoints/send-requests)

## estate-gpu

**RexxOS GPU fabric** — ESTATE; ESTATE_GPU

- **Candidate tasks:** CUSTOM_COMPUTE, TRANSCRIBE, IMAGE_GENERATE.
- **Endpoint template:** `no third-party API endpoint; RexxOS GPU job placement and provider kit`.
- **Auth:** `estate scoped service identity via role/authentication catalogue`.
- **Required registration metadata:** tenant; qualified job/provider; node/fabric zone; GPU capability; storage/memory fabric refs.
- **Representative operations:** `estate job submission, status and result operations; resolve current package API`.
- **Request/result contract:** `typed job and file handles -> status/result refs`.
- **Lifecycle:** estate queue and job execution.
- **Billing units to verify:** actual allocated accelerator seconds/resources.
- **Data-zone gate:** Use common zonal storage/memory/job allocator and authentication roles. Colab/HF backends remain external and separately qualified.
- **Official references:**
  - [https://github.com/animatedads/alchemy](https://github.com/animatedads/alchemy)

## estate-local

**RexxOS node fabric** — ESTATE; ESTATE_JOB

- **Candidate tasks:** CUSTOM_COMPUTE, TRANSCRIBE, OCR.
- **Endpoint template:** `no third-party API endpoint; RexxOS runner/placement`.
- **Auth:** `estate scoped service identity via role/authentication catalogue`.
- **Required registration metadata:** tenant; qualified job; node/fabric zone; CPU/available dependencies; storage/memory refs.
- **Representative operations:** `estate job submission/status/collect through approved interfaces`.
- **Request/result contract:** `typed job and opaque artifact refs -> result refs`.
- **Lifecycle:** estate queue and job execution.
- **Billing units to verify:** allocated CPU seconds/resources.
- **Data-zone gate:** Local/CPU fallback permitted only when explicitly specified and qualified; preserve data-zone guards.
- **Official references:**
  - [https://github.com/animatedads/alchemy](https://github.com/animatedads/alchemy)
