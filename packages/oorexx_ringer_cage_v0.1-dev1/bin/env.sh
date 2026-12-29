# env.sh - source it with RC_HOME set.  Architecture: Tom Dyer.  Claude (Opus 5.6)
: "${ALCHEMY_REPO_ROOT:=$(cd "$RC_HOME/../.." && pwd)}"; Q=$ALCHEMY_REPO_ROOT/packages; : "${RINGER_HOME:=$Q/msqlshim_v0.22-dev3}"
CAGE_FIRST=$RC_HOME/src:$RINGER_HOME:$RINGER_HOME/src
for d in nosqlserver_v0.94-dev13/src oorexx_virtual_ad_v0.1-dev4/src oorexx_steel_cage_machines_v0.1-dev8/src oorexx_ldap_identity oorexx_secret_broker_v0.2/src oorexx_dns_server_v0.1-dev10/src oorexx_crypto_v0.8.6/src runtime_reference_v0.4/src; do [ -d "$Q/$d" ] || { echo "ringer cage: missing $Q/$d" >&2; exit 1; }; CAGE_FIRST=$CAGE_FIRST:$Q/$d; done
CAGE_HOME=$Q/oorexx_steel_cage_v0.1-dev5; LD_LIBRARY_PATH=$Q/oorexx_foreign_runtime_v0.22.6/build:$Q/oorexx_crypto_v0.8.6/native${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}
export ALCHEMY_REPO_ROOT CAGE_FIRST CAGE_HOME LD_LIBRARY_PATH; . "$CAGE_HOME/bin/env.sh"
