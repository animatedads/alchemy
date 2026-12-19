# Dev25 Camera luma adapter

VisionCameraLumaBridge accepts decoded Vision surfaces and a fresh Camera
LumaActivityMap supplied by the caller. A caller-provided lookup maps each
Vision value to a byte luma sample. No implicit colour conversion is assumed.
The grids must match and observations must share source, region and sample
period. Start a new map and bridge at a source, region or timing boundary.

The adapter leaves Camera Behaviour responsible for activity, temporal
tracking and inference. Camera's sample indices are relative to the first
sample; firstTime and lastTime retain the source timestamps. The caller owns
the source clock, calibrated lookup and sampling policy.

The focused test compares V5V encode/decode input with direct luma input
through the unchanged Camera v0.56 activity and temporal classes. It checks
activity, tracks, direction, lookup ownership and rejected boundaries.
The test extracts the relevant class definitions from the pinned Git source
to avoid loading FFmpeg. It verifies the full source SHA-256 before extraction.
It does not qualify live FFmpeg decoding or real video classification.

Run ./test-camera-bridge.sh with ALCHEMY_REPO_ROOT pointing to the estate
checkout. Autobuild supplies this variable. The required source is
packages/camera_behaviour_oorexx_v0.56/CameraFFmpegMediaSource.cls
SHA-256 063ff264bfd08d1a2ffb7b3808959c3dd4d6935df0897dbb91c212c43bc24746.
The ordinary Vision API remains usable without Camera Behaviour.
