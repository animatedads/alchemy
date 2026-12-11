# Bridgeworks native Qt6 qualification
Architecture: Tom Dyer. Test work: ChatGPT GPT-6.2.
Target the accepted oorexx_bridgeworks_v0.1-dev1 (not a replacement or port of the game).
Renderer: animatedads/oorexx branch oodialog-qt6-v0.21; ooDialog classes from its matching v0.37.0 WASM layer as specified by the renderer README. Use the matching assembled Linux kit.
Run with actual ooRexx:
ALCHEMY_REPO_ROOT=/absolute/alchemy OOD_QT6_KIT=/absolute/kit BRIDGEWORKS_EVIDENCE=/absolute/new-evidence sh run_qt6.sh
For desktop/Xvfb, set QT_PLATFORM=xcb and run under a real DISPLAY or xvfb-run.
Tests require the accepted estate versions, use the kit's existing oodqt_test.rex, generate the actual program through Designer, click real native controls, check status text and save screenshots. No headless substitute. The 35 s wait and the runner's 90 s limit are explicit performance gates, not proof of real-time playback. No native PASS claimed until evidence is returned.