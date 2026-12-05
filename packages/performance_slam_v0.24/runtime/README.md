# Reproducing the private development runtime

The recovery environment uses Linux x86-64, g++, CMake, Ninja, ncurses
development headers, uv, Node/npm, jq and FFmpeg. Keep dependencies, built
binaries, models and footage outside the Git repository. No detached Python
process is used for the SLAM media or SQLite implementation.

Pinned source revisions actually built on 5 December 2026:

- https://github.com/ooRexx/ooRexx — `c0188e0744c1803ee95abce50b72fe4df42f0225` (SVN r13811).
- https://github.com/JosepMariaBlasco/oorexxpython — `bd54d66af487ab64fcad966c5abb70558678d418`.
  This upstream bridge now requires r13807+, rather than the older r13704
  minimum recorded in v0.23. Do not substitute the old ForeignPython bridge.

For a private runtime root R, use the checked-out source revisions:

    cmake -S oorexx-source -B "$R/build" -G Ninja -DCMAKE_BUILD_TYPE=Release -DORX_BLD_LVL=13811 -DCMAKE_INSTALL_PREFIX="$R/ooRexx"
    cmake --build "$R/build" -j7
    cmake --install "$R/build"
    export OOREXX_HOME="$R/ooRexx"
    export PATH="$OOREXX_HOME/bin:$PATH"
    export UV_PYTHON_INSTALL_DIR="$R/pythons"
    uv python install 3.9.25 3.12.16
    BUILD="$R/bridge" bash oorexxpython/scripts/build.sh
    "$(uv python find --managed-python 3.12.16)" -m venv "$R/capture-native-env"
    "$R/capture-native-env/bin/pip" install -r runtime/capture-requirements.txt
    source runtime/activate.sh "$R"
    rexx runtime/smoke.rex

The interpreter revision was passed to CMake from the source commit's
git-svn-id, not guessed. If the supplied Python's sysconfig LIBDIR points to a
nonexistent relocation path (e.g. /install/lib), use the uv-managed Python as
above; do not modify or replace the upstream bridge loader. The smoke test
imports NumPy, MediaPipe and OpenCV and executes an in-memory SQLite query
through the genuine `python.cls`.

Capture-specific MediaPipe model assets and full live performance latency
qualification are separate from this runtime smoke test. Restore local v0.23
player assets with that package's documented SHA-256 procedure.
