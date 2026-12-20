# Native MP4 field qualification

The Autobuilder core gate runs eleven native-free metadata tests.
The separate field gate needs a working ooRexx 5 runtime and headers,
a C++17 compiler, make, the matching H.264 runtime libraries
(libavcodec 61, libavutil 59, libswscale 8), and two distinct readable
resident MP4 originals. PNG and JPEG development headers are unnecessary.

Set MEDIA_MP4_REAL_1 and MEDIA_MP4_REAL_2 to local paths and run
`sh run_native_mp4_qualify.sh`. Set OOREXX_ROOT and REXX if needed.
The runner builds the H.264 and raster providers and compares the
canonical adapter with the independent mapper at 5, 30 and 60 seconds
on each original. It checks timestamps, dimensions, RGB24 bytes and
the compressed-read budget. Record runtime revision, source commit,
exit status and test output in the private qualification record.
Keep source media and pixels local. Field PASS requires execution on
both originals. The core receipt alone does not establish field PASS.
