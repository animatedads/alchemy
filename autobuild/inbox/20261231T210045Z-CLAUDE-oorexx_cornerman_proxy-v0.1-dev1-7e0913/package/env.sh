# . env.sh from the package folder: finds the estate packages this one uses.
# ALCHEMY_REPO_ROOT names a clone of animatedads/alchemy; XTP_HOME a built oorexx_xtp (only for XTP).
P=${PROXY_HOME:-$(pwd)}; R=${ALCHEMY_REPO_ROOT:?must name a clone of animatedads/alchemy}/packages
B="$R/oorexx_browser_v0.1-dev31"; D="$B/deps"; T="$R/oorexx_text_extender_v0.1-dev4"
export REXX_PATH="$P/src:$B/oorexx_web_url_v0.1-dev2/src:$B/oorexx_web_transport_v0.1-dev12/src:$B/oorexx_js_engine_v0.9-dev17/src:$B/oorexx_web_browser_v0.1-dev24/src:$B/oorexx_cornerman_browser_v0.1-dev28/src:$D/api-client/src:$D/compress:$D/logging:$D/crypto/src:$D/runtime_reference:$D/foreign:$T/src${XTP_HOME:+:$XTP_HOME/rexx}:$R/oorexx_socket_provider/src"
export LD_LIBRARY_PATH="$D/foreign${XTP_HOME:+:$XTP_HOME/lib}${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
export REXXMAS_FOREIGN_DIR="$D/foreign"
