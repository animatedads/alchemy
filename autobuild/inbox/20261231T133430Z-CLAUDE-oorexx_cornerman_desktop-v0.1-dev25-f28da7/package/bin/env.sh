# The estate parts the desktop app uses, for a checkout of animatedads/alchemy. Sourced, not run.
P="${ALCHEMY_REPO_ROOT:?set ALCHEMY_REPO_ROOT to the alchemy checkout}/packages"
D="$P/oorexx_oodialog_designer_v0.77"
REXX_PATH="$DESK/src:$D/src:$D/plugins/agentbox:$D/plugins/common:$P/oorexx_logging_v0.7/src:$P/oorexx_slam_bostoncrab_v0.76/tests:$P/oorexx_slam_fullnelson_v0.1-dev16:$P/oorexx_slam_controlled_english_v0.3:$P/oorexx_browser_v0.1-dev18/oorexx_cornerman_browser_v0.1-dev16/src:$REXX_PATH"
export REXX_PATH
