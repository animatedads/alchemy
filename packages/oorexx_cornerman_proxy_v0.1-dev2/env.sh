# . env.sh from the package folder: finds the estate packages this one uses.
# ALCHEMY_REPO_ROOT names a clone of animatedads/alchemy; XTP_HOME a built oorexx_xtp (only for XTP).
# It sets REXX_PATH, LD_LIBRARY_PATH and REXXMAS_FOREIGN_DIR and nothing else: its own names begin with _pxe_ and are
# unset again. (dev1 left B, D, P, R and T behind, and so changed those of whoever read it.)
_pxe_p=${PROXY_HOME:-$(pwd)}; _pxe_r=${ALCHEMY_REPO_ROOT:?must name a clone of animatedads/alchemy}/packages
_pxe_b="$_pxe_r/oorexx_browser_v0.1-dev33"; _pxe_d="$_pxe_b/deps"; _pxe_path="$_pxe_p/src"
for _pxe_i in oorexx_web_url oorexx_web_transport oorexx_js_engine oorexx_web_browser oorexx_cornerman_browser; do _pxe_path="$_pxe_path:$(ls -d "$_pxe_b/$_pxe_i"_v*)/src"; done
export REXX_PATH="$_pxe_path:$_pxe_d/api-client/src:$_pxe_d/compress:$_pxe_d/logging:$_pxe_d/crypto/src:$_pxe_d/runtime_reference:$_pxe_d/foreign:$_pxe_r/oorexx_text_extender_v0.1-dev4/src${XTP_HOME:+:$XTP_HOME/rexx}:$_pxe_r/oorexx_socket_provider/src"
export LD_LIBRARY_PATH="$_pxe_d/foreign${XTP_HOME:+:$XTP_HOME/lib}${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
export REXXMAS_FOREIGN_DIR="$_pxe_d/foreign"
unset _pxe_p _pxe_r _pxe_b _pxe_d _pxe_path _pxe_i
