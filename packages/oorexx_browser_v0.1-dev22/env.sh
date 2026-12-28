# . env.sh  from the folder that holds the packages: sets REXX_PATH for all of them
H=${WEB_HOME:-$(pwd)}
one() { ls -d "$H"/$1_v* 2>/dev/null | sort -V | tail -1; }
D="$H/deps"
export REXX_PATH="$(one oorexx_web_url)/src:$(one oorexx_web_transport)/src:$(one oorexx_js_engine)/src:$(one oorexx_web_browser)/src:$(one oorexx_cornerman_browser)/src:$D/api-client/src:$D/compress:$D/logging:$D/crypto/src:$D/runtime_reference:$D/foreign${REXX_PATH:+:$REXX_PATH}"
export LD_LIBRARY_PATH="$D/foreign${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
export REXXMAS_FOREIGN_DIR="$D/foreign"
