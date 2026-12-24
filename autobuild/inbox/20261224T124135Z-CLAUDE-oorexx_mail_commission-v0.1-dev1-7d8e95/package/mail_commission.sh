#!/bin/sh
# mail_commission.sh COMMAND ... -- starts mail_commission.rex with what it needs from this checkout.  Claude (Opus 5.6), 24 Dec 2026.
# Every file it makes is readable by its owner only.
umask 077
HERE=$(cd "$(dirname "$0")" && pwd)
R=${ALCHEMY_REPO_ROOT:-$(cd "$HERE/../.." && pwd)}
IMAP=oorexx_imap_v0.1-dev23
[ -f "$R/packages/$IMAP/bin/imap_user.rex" ] || { echo "mail_commission: $R/packages has no $IMAP (set ALCHEMY_REPO_ROOT to the checkout)" >&2; exit 2; }
command -v rexx >/dev/null 2>&1 || { echo "mail_commission: no rexx on the PATH" >&2; exit 2; }
command -v openssl >/dev/null 2>&1 || { echo "mail_commission: no openssl on the PATH" >&2; exit 2; }
X=$HERE
for p in $IMAP/src oorexx_rasenfalcon_auth_roles_v0.1-dev2/src alchemy_secured_dispatch_v0.1-dev6/src oorexx_access_roles_v0.1-dev3/src oorexx_memory_fabric_xtp_candidate11/vendor/storage-zoning \
  oorexx_access_permissions_v0.2/src alchemy_objects_v0.8/src oorexx_crypto_v0.8.7/src runtime_reference_v0.4/src oorexx_foreign_runtime_v0.22.6/rexx institutional_policy_v0.8/src security_effect_v0.14/src \
  wire_ui_server_v0.17/src oorexx_ldap_identity_v0.1-dev9/src oorexx_ldap_identity_v0.1-dev9 oorexx_secret_broker_v0.2/src oorexx_socket_provider/src oorexx_api_client_v0.4.1/src oorexx_instrumentation_mesh/src \
  oorexx_logging_v0.7/src oorexx_storage_fabric/src oorexx_storage_fabric nosqlserver_v0.92-dev1/src oorexx_smtp_secure_stack_v0.1-dev9.2/src oorexx_smtp_secure_stack_v0.1-dev9.2; do X=$X:$R/packages/$p; done
export REXX_PATH="$X${REXX_PATH:+:$REXX_PATH}" MAIL_IMAP_USER="$R/packages/$IMAP/bin/imap_user.rex"
export LD_LIBRARY_PATH="$R/packages/oorexx_foreign_runtime_v0.22.6/build:$R/packages/oorexx_crypto_v0.8.7/native${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
exec rexx "$HERE/mail_commission.rex" "$@"
