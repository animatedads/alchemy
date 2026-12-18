#!/bin/sh
set -eu
cd "$(dirname "$0")/.."
: "${ALCHEMY_REPO_ROOT:?estate repository required}"
P="$ALCHEMY_REPO_ROOT/packages"
: "${RF_AUTH_ROOT:=$P/oorexx_rasenfalcon_auth_roles_v0.1-dev2}"
export OOREXX_DIPLOMACY_ROOT="$P/oorexx_diplomacy_v0.1-dev7r1"
export REXX_PATH="$PWD/src:$P/oorexx_api_client_v0.4.1/src:$RF_AUTH_ROOT/src:$P/oorexx_access_roles_v0.1-dev2/src:$P/oorexx_access_permissions_v0.2/src:$P/alchemy_objects_v0.8/src:$P/oorexx_crypto_v0.8.5/src:$P/institutional_policy_v0.8/src:$P/security_effect_v0.14/src:$P/wire_ui_server_v0.17/src:$P/alchemy_secured_dispatch_v0.1-dev3/src:$P/oorexx_ldap_identity_v0.1-dev9/src:$P/oorexx_ldap_identity_v0.1-dev9:$P/oorexx_secret_broker_v0.2/src:$P/oorexx_queue_fabric_v0.9-dev6/src:$P/runtime_reference_v0.4/src:$P/oorexx_foreign_runtime_v0.22.6/rexx:$OOREXX_DIPLOMACY_ROOT/src:$P/oorexx_logging_v0.7/src:${REXX_PATH:-}"
export LD_LIBRARY_PATH="$P/oorexx_foreign_runtime_v0.22.6/build:$P/oorexx_crypto_v0.8.5/native:${LD_LIBRARY_PATH:-}:/usr/local/lib:/usr/lib"
export DIP_RUN_FOLDER=$(mktemp -d)
trap 'rm -rf "$DIP_RUN_FOLDER"' EXIT HUP INT TERM
umask 077
launcher="$P/alchemy_secured_dispatch_v0.1-dev3/tests/with_crypto_provider.rex"
rexx "$launcher" tests/secured.rex
rexx "$launcher" tests/design.rex
rexx "$launcher" tests/mixed.rex
