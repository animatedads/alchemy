# . env.sh from the package folder: finds the estate packages this one uses.
# ALCHEMY_REPO_ROOT names a clone of animatedads/alchemy; XTP_HOME a built oorexx_xtp (only for XTP).
P=${PROXY_HOME:-$(pwd)}; R=${ALCHEMY_REPO_ROOT:?must name a clone of animatedads/alchemy}/packages
B="$R/oorexx_browser_v0.1-dev32"; D="$B/deps"; T="$R/oorexx_text_extender_v0.1-dev4"
one() { ls -d "$B/$1"_v*; }          # each part of the browser is there once
export REXX_PATH="$P/src:$(one oorexx_web_url)/src:$(one oorexx_web_transport)/src:$(one oorexx_js_engine)/src:$(one oorexx_web_browser)/src:$(one oorexx_cornerman_browser)/src:$D/api-client/src:$D/compress:$D/logging:$D/crypto/src:$D/runtime_reference:$D/foreign:$T/src${XTP_HOME:+:$XTP_HOME/rexx}:$R/oorexx_socket_provider/src"
export LD_LIBRARY_PATH="$D/foreign${XTP_HOME:+:$XTP_HOME/lib}${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
export REXXMAS_FOREIGN_DIR="$D/foreign"
