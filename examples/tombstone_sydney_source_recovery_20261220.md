# Sydney Harbour source recovery

Recovered the camera registration v0.25, dual camera v0.26, normal traffic v0.29 and causal AOI v0.31 source from the supplied delivery archives. Architecture: Tom Dyer. Source recovery and update: ChatGPT.

C sources compile with GCC using -O2 -Wall -Wextra. Shell syntax and Python compilation were checked locally. Native ooRexx execution requires the estate runtime.

Run the v0.26 source/run_dual_camera.sh and v0.29 source/run_three.sh with the original video paths and a separate output directory. These scripts require FFmpeg, ffprobe, a C compiler and ooRexx. The v0.25 scripts require the registered screenshot or original video; compile both C utilities beside the scripts first.

The v0.31 scripts use the flat source directory in this repository. Replay and native negative tests additionally require the original V5B and corresponding .nodes.psv fixture files from the delivery archive in fixtures/. These binary files and the original videos are not included. The ooRexx evidence checks use the included text evidence. The historical v0.26 auxiliary scripts retain their original path defaults and require local path configuration. Full video replay has not been rerun in this workspace.
