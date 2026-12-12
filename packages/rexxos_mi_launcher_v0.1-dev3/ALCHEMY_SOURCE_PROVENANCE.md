# Provenance

Architecture Tom Dyer; coding/local tests ChatGPT. Dev1 qualification wrapper Claude (Opus 5.5). Exact source Git blobs from local r13938 passing suite:

src/MiLauncher.cls 1c3b1ac6eb8590253f975bed378b3a9276915e84
tests/test.rex 793f8d27cf6ea87be7992540c19a3692d1822894
bin/mi-image cce4a359e20e19677dfce740d2cb5dabfcf60083
bin/mi-namespace-exec 334501e857bbbcf0c34142e943ab1057ad487dbf
bin/stage-image.sh 50c47e4705d8ca7513e7139ee4a091f55263975c
test.sh b95bed893a27f1c029a61181636fabcf21fd54db
tests/test-image.sh 414c5ec5f534927e202f5000c35e67e8df01bc53

Local 88 PASS, including seven new interrupt assertions. The Autobuild wrapper is based on the accepted dev1 wrapper, extended to run both suites and validate counts. No production deployment.
