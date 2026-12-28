#!/bin/sh
# Every package's own tests, then the boundaries. From the folder that holds the packages.
set -e
cd "$(dirname "$0")"; WEB_HOME=$PWD; export WEB_HOME; . ./env.sh
"${REXX:-rexx}" oorexx_web_url_v*/tests/test_url.rex
sh oorexx_web_transport_v*/tests/run.sh
sh oorexx_js_engine_v*/tests/run.sh | grep -E "PASS|FAIL"
sh oorexx_web_browser_v*/tests/run.sh
sh oorexx_cornerman_browser_v*/tests/run.sh
python3 oorexx_browser_panel_v*/tests/in_terminal.py "$PWD"/oorexx_browser_panel_v*
python3 oorexx_browser_panel_v*/tests/in_terminal.py "$PWD"/oorexx_browser_panel_v* examples/panel-home.html "Choose a line" "Requests:" "JavaScript log:"
"${REXX:-rexx}" tests/check_boundaries.rex
