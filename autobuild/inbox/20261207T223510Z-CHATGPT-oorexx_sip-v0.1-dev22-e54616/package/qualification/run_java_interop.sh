#!/usr/bin/env bash
# Explicit, fail-closed independent peer qualification. No dependency acquisition,
# inherited JVM/REXX search paths, mocked BSF, or external production listeners.
set -euo pipefail
ROOT=$(cd "$(dirname "$0")/.." && pwd)
: "${ALCHEMY_REPO_ROOT:?set to estate checkout}"
: "${OOREXX_ROOT:?set to installed ooRexx prefix}"
: "${JAVA_HOME:?set to selected Java installation}"
: "${BSF_HOME:?set to unpacked BSF4ooRexx root}"
: "${BSF_JAR:?set to selected bridge jar}"
: "${BSF_NATIVE_LIBRARY:?set to selected Linux amd64 native bridge}"
: "${JAIN_SIP_JAR:?set to JAIN SIP RI jar}"
: "${SIP_LOG_JAR:?set to compatible reload4j jar}"
: "${ECJ_JAR:?set to ECJ compiler jar}"
for p in "$ALCHEMY_REPO_ROOT" "$OOREXX_ROOT" "$JAVA_HOME" "$BSF_HOME" "$BSF_JAR" "$BSF_NATIVE_LIBRARY" "$JAIN_SIP_JAR" "$SIP_LOG_JAR" "$ECJ_JAR"; do
  [[ $p == /* ]] || { echo "absolute dependency path required" >&2; exit 2; }
done
verify() { printf '%s  %s\n' "$1" "$2" | sha256sum --check --strict; }
verify edc0d8f97be6c5bcf930fe30d4d3f41b861383ef0987310de1ecbc6e62b9e7c4 "$BSF_HOME/BSF.CLS"
verify be532c1291e81edc5b9c809ef36705c2dd1bba1195ea01b574b32ea56d9f0217 "$BSF_JAR"
verify 45d76801ef466087511a219f2aeb9033d06e85e04ae859cf674677c593ff3c59 "$BSF_NATIVE_LIBRARY"
verify 3f322876c22ad1829529315722a055f922044e1d1c2d04e3b7956f451e822db5 "$JAIN_SIP_JAR"
verify e71115175c4b080cf51dd72097165ea001ff9fafdc4f79d88049d0b1ecca979c "$SIP_LOG_JAR"
verify 05cc22a24e7982970f63a405fc6c820bc80b806f27f3c5a6236fc475f8f7152b "$ECJ_JAR"
test -f "$JAVA_HOME/lib/server/libjvm.so"
export REXX="$OOREXX_ROOT/bin/rexx"
test -x "$REXX"
P="$ALCHEMY_REPO_ROOT/packages"
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
mkdir -p "$work/rtp" "$work/sip" "$work/bridge" "$work/classes"
cp -a "$P/oorexx_rtp_v0.1-dev8/native" "$P/oorexx_rtp_v0.1-dev8/Makefile" "$work/rtp/"
cp -a "$ROOT/native" "$ROOT/Makefile" "$work/sip/"
make -C "$work/rtp" OOREXX_ROOT="$OOREXX_ROOT"
make -C "$work/sip" OOREXX_ROOT="$OOREXX_ROOT"
cp "$BSF_NATIVE_LIBRARY" "$work/bridge/libBSF4ooRexx850.so"
ln -s libBSF4ooRexx850.so "$work/bridge/libBSF4ooRexx.so"
export LD_LIBRARY_PATH="$work/bridge:$JAVA_HOME/lib/server:$JAVA_HOME/lib:$work/sip/build:$work/rtp/build:$OOREXX_ROOT/lib:$P/oorexx_foreign_runtime_v0.22.6/build"
export REXX_PATH="$BSF_HOME:$ROOT/src:$P/oorexx_rtp_v0.1-dev8/src:$P/oorexx_socket_provider/src:$ROOT/tests/logging_stub:$OOREXX_ROOT/bin:$P/oorexx_crypto_v0.8.5/src:$P/runtime_reference_v0.4/src:$P/oorexx_foreign_runtime_v0.22.6/rexx:$ROOT/tests:$P/oorexx_ldap_identity_v0.1-dev9/src:$P/oorexx_secret_broker_v0.2/src:$P/alchemy_objects_v0.8/src:$P/alchemy_secured_dispatch_v0.1-dev6/src:$P/oorexx_access_roles_v0.1-dev3/src:$P/oorexx_access_permissions_v0.2/src:$P/institutional_policy_v0.8/src:$P/security_effect_v0.14/src:$P/wire_ui_server_v0.17/src:$P/oorexx_memory_fabric_xtp_candidate8/vendor/storage-zoning"
export PATH="$JAVA_HOME/bin:$OOREXX_ROOT/bin:/usr/bin:/bin"
unset JAVA_TOOL_OPTIONS JDK_JAVA_OPTIONS _JAVA_OPTIONS
"$JAVA_HOME/bin/java" -version
"$REXX" -v
"$JAVA_HOME/bin/java" -jar "$ECJ_JAR" -17 -cp "$JAIN_SIP_JAR:$SIP_LOG_JAR" -d "$work/classes" "$ROOT/tests/java/JainSipPeer.java"
export CLASSPATH="$BSF_JAR:$work/classes:$JAIN_SIP_JAR:$SIP_LOG_JAR"
for admission in local zonal; do
  for backend in native foreign crypto; do
    for mode in normal loss; do
      echo "== JAIN-SIP $admission $backend $mode =="
      SIP_TEST_ADMISSION=$admission SIP_CRYPTO_BACKEND=$backend SIP_TEST_MODE=$mode python3 "$ROOT/tests/java/run_interop.py"
    done
  done
done
echo "PASS real BSF4ooRexx JAIN-SIP normal and packet-loss qualification"
