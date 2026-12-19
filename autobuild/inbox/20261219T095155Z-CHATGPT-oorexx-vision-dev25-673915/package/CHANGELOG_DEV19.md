# dev19: V5V snapshot isolation

Fixes a mutable-buffer alias in V5VTemporalCodec: admitted keyframe records and encoder/decoder previous-frame bases must not retain caller-owned mutable VisionSurface references. Copy packed samples and observation metadata at the admission boundary. Add test_v5v_snapshot_isolation.rex.

Qualification: source-level check only in this environment. Runtime test remains required. No Camera Behaviour authority moved into Vision.
