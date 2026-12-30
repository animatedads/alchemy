# env.sh - REXX_PATH for Brand: source it with BRAND_HOME set.  Architecture: Tom Dyer.  Claude (Fable 5.2)
# The evidence engine (ChatGPT) and what it needs are taken by name from the estate, unchanged.
: "${ALCHEMY_REPO_ROOT:=$(cd "$BRAND_HOME/../.." && pwd)}"; Q=$ALCHEMY_REPO_ROOT/packages; R=$BRAND_HOME/src
for d in brand_interaction_effect_v0.6/src alchemy_objects_v0.8/src oorexx_crypto_v0.8.5/src; do [ -d "$Q/$d" ] || { echo "brand: missing $Q/$d" >&2; exit 1; }; R=$R:$Q/$d; done
REXX_PATH=$R${REXX_PATH:+:$REXX_PATH}; LD_LIBRARY_PATH=$Q/oorexx_crypto_v0.8.5/native${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}; export ALCHEMY_REPO_ROOT REXX_PATH LD_LIBRARY_PATH
