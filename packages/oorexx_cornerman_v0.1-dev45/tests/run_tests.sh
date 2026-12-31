#!/bin/sh
# Cornerman v0.1-dev36 tests. Architecture: Tom Dyer. Code: Claude (Opus 5.5); dev18, dev24 and dev26 to dev29 Claude (Fable 5.2); dev25 and dev30 to dev36 Claude (Opus 5.6).
#   second opinion and key vault (34, sealed REQ-00008207)
#   e-mail one-time-link sign-in S01-S14 and grid contracts G01-G19 (33, sealed REQ-00008221)
#   corporate policy, residency and tenant move P/A/R/U/Z/T (34, sealed REQ-00008237)
#   Sovereign Fronted F01-F21 (21, sealed REQ-00008243); needs oorexx_spreadsheet_intentions (src), unzip and zip
#   C8 OAuth for MCP clients O01-O21 (21, sealed REQ-00008283); needs oorexx_callback_auth (src) and oorexx_crypto_auth (src)
#   dev6 front doors through roles and the Security Manager CS01-CS18 (18, sealed REQ-00008323); needs
#   alchemy_secured_dispatch_v0.1-dev2, oorexx_access_roles_v0.1-dev2, oorexx_access_permissions_v0.2,
#   alchemy_objects_v0.8, institutional_policy_v0.8, security_effect_v0.14. CS17 is this script's own:
#   the 143 earlier expectations, run with the front doors in place.
#   dev7 files and storage FS01-FS16 (16, sealed REQ-00008337); needs oorexx_https_server_v0.4.5 (rexx).
#   FS16 is this script's own: the 161 expectations before it, with files moving by tickets.
#   dev8 company admin console AD01-AD15 (sealed REQ-00008337) and zonal role authorization ZN01-ZN10
#   (sealed REQ-00008427); needs alchemy_secured_dispatch_v0.1-dev6, oorexx_access_roles_v0.1-dev3,
#   StorageZoning.cls from oorexx_memory_fabric_xtp_candidate8/vendor/storage-zoning, Crypto v0.8.5.
#   AD15 and ZN10 are this script's own: the 177 expectations before them.
#   dev9 the MCP and web doors on zonal ApplicationAuthorization DZ01-DZ16 (sealed REQ-00008609);
#   the same kit. DZ16 is this script's own: the 202 expectations before it. Every test node's zone
#   file is made in scratch by tests/TestZones.cls.
#   dev10 work routed to a competent service SV01-SV16 (sealed REQ-00008685); kit adds
#   oorexx_cornerman_provider_gateway_v0.1-dev3 (ChatGPT). SV16 is this script's own: the 218 before it.
#   dev11 the operator's tool to check and sign zone.book and services.book BK01-BK16 (sealed REQ-00008733);
#   the same kit. BK16 is this script's own: the 234 before it.
#   dev12 the per-node zone.book script tools/cornerman_books_node.rex NB01-NB17 (sealed REQ-00008757);
#   NB16 supersedes DZ14's byte-for-byte clause. NB17 is this script's own: the 250 before it.
#   dev13 the sovereign node's public name SN01-SN05 (sealed REQ-00008769); SN01 supersedes S02's host for
#   UKEU nodes. SN05 is this script's own: the 267 before it.
#   dev14 sign-in mail through the SMTP Secure Stack in the same process ML01-ML11 (sealed REQ-00008883);
#   kit: oorexx_smtp_secure_stack_v0.1-dev7.8 (ChatGPT) and its dependencies. ML11 is this script's own:
#   the 272 before it.
#   dev15 the key check, keys scan and keys check, and tools/cornerman_keys_node.rex KY01-KY16 (sealed
#   REQ-00008899); needs openssl(1). KY16's last clause is this script's own: the 283 before it.
#   dev16 no shell NS01-NS09 (sealed REQ-00009009): with_crypto.rex installs tests/NoShellGuard.cls, a
#   Security Manager refusing COMMAND, on every Cornerman package but CornermanKeys.cls; NS03 (every
#   in-process battery under it, nothing refused) and NS09 (the 299 before) are this script's own.
#   dev17 the estate's own tools ES01-ES09 (sealed REQ-00009193): crypto through Foreign Runtime in
#   cornerman.rex too, archives through oorexx_archive, one random source; ES04-ES06 supersede NS05,
#   NS06 and NS07's format words. ES09 is this script's own: the 308 before.
#   dev23 channel products as plugins: PL01-PL10, PL12-PL15, PM01-PM04, PM08, PM09 of the v0.1 seal list
#   (sphere cornerman-plugins; list sealed REQ-00013633, battery tests/plugins/expected.txt sealed REQ-00013667);
#   the test plugins are tests/plugins/fixtures. No count of earlier expectations is sealed for it.
#   dev24 the MCP protocol adapter PM05-PM07 (v0.1 seal list) and MA01-MA11, and the book tool for
#   plugins.book BP01-BP08 (both sealed REQ-00013727); PV02 (tests/mcp/versions.txt) is this script's own:
#   the 394 before, and the versions. The same kit; no new package.
#   dev25 the HTTPS listener HL01-HL14, LV01-LV06 and typed plugin answers TV01-TV02 (sealed REQ-00013745);
#   PV03 is this script's own: the 417 before, and the versions. Kit: oorexx_https_server_v0.4.5 (in place of
#   v0.4.4); the live half needs curl(1) and openssl(1).
#   dev26 JSON text read correctly JT01-JT08 (sealed REQ-00013829) and the addendum JT09, PV05 (sealed
#   REQ-00013833); PV04 is this script's own: the 440 before, and the versions. The same kit.
#   dev27 the selftest command and the MI manifest ST01-ST11 (sealed REQ-00013929) and the addendum ST12
#   dev28 mail by SMTP submission SB01-SB14 and the test mailer OB01-OB04 (sealed REQ-00014047)
#   dev29 honest client metadata support CM01-CM03 and the manifest's optional line MF01 (sealed REQ-00014111)
#   dev30 second opinions that reach the provider OU01-OU17 (sealed REQ-00014147); kit adds
#   oorexx_api_client_v0.4.1 (ChatGPT). PV09 is this script's own: the 488 before, and the versions
#   dev31 the person's own pages /keys and /opinions KP01-KP13 (sealed REQ-00014199); PV10 as before
#   (sealed REQ-00013941); PV06 is this script's own: the 451 before, and the versions. Code Claude (Fable 5.2).
#   Gate, not sealed (declared on lane sleeper-hold): every class answers its own ~module_version and
#   ~module_lastChanged (tests/module_versions.rex).
# Every battery runs under tests/with_crypto.rex, which installs the Crypto v0.8.4 Foreign Runtime provider.
# Needs ooRexx 5.3 (with json.cls) and an alchemy checkout (ALCHEMY_REPO_ROOT, exported by autobuild):
#   oorexx_slam_sleeperhold_v0.3 and its dependencies: oorexx_logging_v0.7, oorexx_crypto_v0.8.3,
#   oorexx_rexxsql_backend_v0.1.1, oorexx_native_database_backends, runtime_reference_v0.4,
#   oorexx_foreign_runtime_v0.22.6, wire_ui_server_v0.17 (WireUIProtocol.cls); dev6 moves Crypto to v0.8.4.
# librexxsql.so is built with oorexx_rexxsql_backend's tools/build_rexxsql.sh; set REXXSQL_LIB to reuse one.
# Overrides for a local run: WIREUI_SRC (WireUIProtocol.cls dir), JSON_CLS_DIR (json.cls dir).
here=$(cd "$(dirname "$0")/.." && pwd)
root=${ALCHEMY_REPO_ROOT:-$(cd "$here/../.." && pwd)}
P="$root/packages"
HOLD="$P/oorexx_slam_sleeperhold_v0.3"
W=$(mktemp -d); trap 'rm -rf "$W"' EXIT
fail=0
if [ -n "${REXXSQL_LIB:-}" ]; then LIB="$REXXSQL_LIB"; else
  echo "== build librexxsql.so (oorexx_rexxsql_backend_v0.1.1)"
  sh "$P/oorexx_rexxsql_backend_v0.1.1/tools/build_rexxsql.sh" "$W/lib" || exit 1
  LIB="$W/lib"
fi
WIREUI=${WIREUI_SRC:-$P/wire_ui_server_v0.17/src}
EXTRA=${JSON_CLS_DIR:+:$JSON_CLS_DIR}
SMTP="$P/oorexx_smtp_secure_stack_v0.1-dev7.8"
SMTPKIT="$SMTP:$SMTP/src:$P/oorexx_socket_provider/src:$P/oorexx_storage_fabric_v0.1-dev23/src:$P/oorexx_rasenfalcon_auth_roles_v0.1-dev2/src:$P/oorexx_ldap_identity_v0.1-dev9/src:$P/oorexx_secret_broker_v0.2/src:$P/oorexx_ldap_identity_v0.1-dev9:$P/oorexx_queue_fabric_v0.9-dev15/src"
export RF_SMTP_BRIDGE_DIR="${RF_SMTP_BRIDGE_DIR:-$SMTP/bridge}"
KIT="$P/oorexx_https_server_v0.4.5/rexx:$P/oorexx_api_client_v0.4.1/src:$P/alchemy_secured_dispatch_v0.1-dev6/src:$P/oorexx_access_roles_v0.1-dev3/src:$P/oorexx_memory_fabric_xtp_candidate8/vendor/storage-zoning:$P/oorexx_cornerman_provider_gateway_v0.1-dev3:$P/oorexx_access_permissions_v0.2/src:$P/alchemy_objects_v0.8/src:$P/oorexx_work_load_units_v0.12/src:$P/institutional_policy_v0.8/src:$P/security_effect_v0.14/src"
export REXX_PATH="$here:$HOLD:$P/oorexx_spreadsheet_intentions/src:$P/oorexx_callback_auth/src:$P/oorexx_crypto_auth/src:$KIT:$WIREUI:$P/oorexx_logging_v0.7/src:$P/oorexx_rexxsql_backend_v0.1.1/src:$P/oorexx_native_database_backends/src:$P/oorexx_crypto_v0.8.5/src:$P/runtime_reference_v0.4/src:$P/oorexx_foreign_runtime_v0.22.6/rexx:$SMTPKIT$EXTRA${REXX_PATH:+:$REXX_PATH}"
export LD_LIBRARY_PATH="$LIB:$P/oorexx_foreign_runtime_v0.22.6/build:$P/oorexx_crypto_v0.8.5/native${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
BRIDGE="$P/oorexx_crypto_v0.8.5/native/openssl_direct.bridge.json"
RUN="rexx tests/with_crypto.rex"
cd "$here" || exit 2

echo "== seals"
for d in opinion signin policy fronted oauth secured files admin zones doors services books nodebooks sovereign mail keys noshell estate submit fresh datedopinion nelson async plugins mcp bookplugins listener jsontext selftest mailsubmit clientmeta outside userpages vendorrules allowance programs exempt questions waitroom ownmi claudesignin approvals linked usetool pages; do
  (cd tests/$d && sha256sum -c --quiet SEAL.sha256) && echo "PASS seal: tests/$d unchanged" || { echo "FAIL seal: tests/$d changed since sealing"; fail=1; }
done

# check IDPATTERN EXPECTEDFILE OUTFILE LABEL
passes=0
check() {
  grep -E "^$1 " "$2" | cut -d' ' -f1 | sort > "$W/e.ids"
  grep -E "^$1 PASS$" "$3" | cut -d' ' -f1 | sort > "$W/p.ids"
  if diff "$W/e.ids" "$W/p.ids" > /dev/null; then
    echo "PASS $4: $(wc -l < "$W/p.ids" | tr -d ' ') of $(wc -l < "$W/e.ids" | tr -d ' ') sealed expectations"
    passes=$((passes + $(wc -l < "$W/p.ids")))
  else
    echo "FAIL $4:"; grep -v ' PASS$' "$3"; fail=1
  fi
}

echo "== second opinion and key vault"
mkdir "$W/op"; $RUN tests/unit_opinion.rex "$W/op" "$HOLD" "$BRIDGE" > "$W/opinion.out" 2>&1
check '[VGPCKBR][0-9]{2}' tests/opinion/expected.txt "$W/opinion.out" "second opinion"

echo "== sign-in"
mkdir "$W/si"; $RUN tests/unit_signin.rex "$W/si" > "$W/signin.out" 2>&1
check 'S[0-9]{2}' tests/signin/expected.txt "$W/signin.out" "sign-in"

echo "== grid contracts"
mkdir "$W/gr"; $RUN tests/unit_grid.rex "$W/gr" "$HOLD" "$BRIDGE" > "$W/grid.out" 2>&1
check 'G[0-9]{2}' tests/signin/expected.txt "$W/grid.out" "grid contracts"

echo "== corporate policy, residency, tenant move"
mkdir "$W/po"; $RUN tests/unit_policy.rex "$W/po" "$HOLD" "$BRIDGE" > "$W/policy.out" 2>&1
check '[PARUZT][0-9]{2}' tests/policy/expected.txt "$W/policy.out" "policy and residency"

echo "== Sovereign Fronted"
mkdir "$W/fr"; $RUN tests/unit_fronted.rex "$W/fr" "$HOLD" "$BRIDGE" > "$W/fronted.out" 2>&1
check 'F[0-9]{2}' tests/fronted/expected.txt "$W/fronted.out" "Sovereign Fronted"

echo "== C8 OAuth for MCP clients"
mkdir "$W/oa"; $RUN tests/unit_oauth.rex "$W/oa" "$HOLD" "$BRIDGE" > "$W/oauth.out" 2>&1
check 'O[0-9]{2}' tests/oauth/expected.txt "$W/oauth.out" "OAuth for MCP clients"

# CS17: all 143 earlier expectations, with the front doors in place
earlier=$passes
echo "== dev6 front doors through roles and the Security Manager"
mkdir "$W/cs"; $RUN tests/unit_secured.rex "$W/cs" "$HOLD" "$BRIDGE" > "$W/secured.out" 2>&1
if [ $fail -eq 0 ] && [ "$earlier" -eq 143 ]; then echo "CS17 PASS" >> "$W/secured.out"; else echo "CS17 FAIL $earlier of 143 earlier expectations" >> "$W/secured.out"; fi
check 'CS[0-9]{2}' tests/secured/expected.txt "$W/secured.out" "front doors"
grep -E '^CS18 timing' "$W/secured.out"

# FS16: all 161 expectations before it, with files moving by tickets
before=$passes
echo "== dev7 files and storage"
mkdir "$W/fs"; $RUN tests/unit_files.rex "$W/fs" "$HOLD" "$BRIDGE" > "$W/files.out" 2>&1
if [ $fail -eq 0 ] && [ "$before" -eq 161 ]; then echo "FS16 PASS" >> "$W/files.out"; else echo "FS16 FAIL $before of 161 earlier expectations" >> "$W/files.out"; fi
check 'FS[0-9]{2}' tests/files/expected.txt "$W/files.out" "files and storage"

# AD15 and ZN10: all 177 expectations before them
before=$passes
echo "== dev8 company admin console under zonal role authorization"
mkdir "$W/ad"; $RUN tests/unit_admin.rex "$W/ad" "$HOLD" "$BRIDGE" > "$W/admin.out" 2>&1
if [ $fail -eq 0 ] && [ "$before" -eq 177 ]; then echo "AD15 PASS" >> "$W/admin.out"; echo "ZN10 PASS" >> "$W/admin.out"; else echo "AD15 FAIL $before of 177 earlier expectations" >> "$W/admin.out"; echo "ZN10 FAIL $before of 177" >> "$W/admin.out"; fi
check 'AD[0-9]{2}' tests/admin/expected.txt "$W/admin.out" "company admin console"
check 'ZN[0-9]{2}' tests/zones/expected.txt "$W/admin.out" "zonal role authorization"

# DZ16: all 202 expectations before it, with both doors zonal (dev9)
before=$passes
echo "== dev9 the MCP and web doors on zonal ApplicationAuthorization"
mkdir "$W/dz"; $RUN tests/unit_doors.rex "$W/dz" "$HOLD" "$BRIDGE" > "$W/doors.out" 2>&1
if [ $fail -eq 0 ] && [ "$before" -eq 202 ]; then echo "DZ16 PASS" >> "$W/doors.out"; else echo "DZ16 FAIL $before of 202 earlier expectations" >> "$W/doors.out"; fi
check 'DZ[0-9]{2}' tests/doors/expected.txt "$W/doors.out" "zonal front doors"
grep -E '^DZ15 timing' "$W/doors.out"

# SV16: all 218 expectations before it, with the service routing in place (dev10)
before=$passes
echo "== dev10 work routed to a competent service, in zone"
mkdir "$W/sv"; $RUN tests/unit_services.rex "$W/sv" "$HOLD" "$BRIDGE" > "$W/services.out" 2>&1
if [ $fail -eq 0 ] && [ "$before" -eq 218 ]; then echo "SV16 PASS" >> "$W/services.out"; else echo "SV16 FAIL $before of 218 earlier expectations" >> "$W/services.out"; fi
check 'SV[0-9]{2}' tests/services/expected.txt "$W/services.out" "service routing"

# BK16: all 234 expectations before it, with the operator's book tool in place (dev11)
before=$passes
echo "== dev11 the operator's tool to check and sign zone.book and services.book"
mkdir "$W/bk"; $RUN tests/unit_books.rex "$W/bk" "$HOLD" "$BRIDGE" > "$W/books.out" 2>&1
if [ $fail -eq 0 ] && [ "$before" -eq 234 ]; then echo "BK16 PASS" >> "$W/books.out"; else echo "BK16 FAIL $before of 234 earlier expectations" >> "$W/books.out"; fi
check 'BK[0-9]{2}' tests/books/expected.txt "$W/books.out" "operator book tool"

# NB17: all 250 expectations before it, with the per-node script in place (dev12)
before=$passes
echo "== dev12 the per-node zone.book script"
mkdir "$W/nb"; $RUN tests/unit_nodebooks.rex "$W/nb" "$HOLD" "$BRIDGE" > "$W/nodebooks.out" 2>&1
if [ $fail -eq 0 ] && [ "$before" -eq 250 ]; then echo "NB17 PASS" >> "$W/nodebooks.out"; else echo "NB17 FAIL $before of 250 earlier expectations" >> "$W/nodebooks.out"; fi
check 'NB[0-9]{2}' tests/nodebooks/expected.txt "$W/nodebooks.out" "per-node zone.book script"

# SN05: all 267 expectations before it, with sign-in links following the node (dev13)
before=$passes
echo "== dev13 the sovereign node's public name"
mkdir "$W/sn"; $RUN tests/unit_sovereign.rex "$W/sn" "$HOLD" "$BRIDGE" > "$W/sovereign.out" 2>&1
if [ $fail -eq 0 ] && [ "$before" -eq 267 ]; then echo "SN05 PASS" >> "$W/sovereign.out"; else echo "SN05 FAIL $before of 267 earlier expectations" >> "$W/sovereign.out"; fi
check 'SN[0-9]{2}' tests/sovereign/expected.txt "$W/sovereign.out" "sovereign node public name"

# ML11: all 272 expectations before it, with the SMTP mail path in place (dev14)
before=$passes
echo "== dev14 sign-in mail through the SMTP Secure Stack"
mkdir "$W/ml"; $RUN tests/unit_mail.rex "$W/ml" "$HOLD" "$BRIDGE" > "$W/mail.out" 2>&1
if [ $fail -eq 0 ] && [ "$before" -eq 272 ]; then echo "ML11 PASS" >> "$W/mail.out"; else echo "ML11 FAIL $before of 272 earlier expectations" >> "$W/mail.out"; fi
check 'ML[0-9]{2}' tests/mail/expected.txt "$W/mail.out" "sign-in mail through the SMTP Secure Stack"

# KY16: all 283 expectations before it, with the key check in place (dev15)
before=$passes
echo "== dev15 the key check"
mkdir "$W/ky"; $RUN tests/unit_keys.rex "$W/ky" "$HOLD" "$BRIDGE" > "$W/keys.out" 2>&1
if [ $fail -eq 0 ] && [ "$before" -eq 283 ]; then :; else sed -i 's/^KY16 PASS$/KY16 FAIL '"$before"' of 283 earlier expectations/' "$W/keys.out"; fi
check 'KY[0-9]{2}' tests/keys/expected.txt "$W/keys.out" "the key check"

# dev16: no shell
before=$passes
echo "== dev16 no shell"
mkdir "$W/ns"; $RUN tests/unit_noshell.rex "$W/ns" "$HOLD" "$BRIDGE" > "$W/noshell.out" 2>&1
guarded=0; unguarded=""
for b in signin grid policy fronted oauth secured files admin doors services books sovereign mail; do
  if grep -Eq '^GUARD installed on [1-9][0-9]* Cornerman packages$' "$W/$b.out" && grep -qx 'GUARD refused 0' "$W/$b.out"; then guarded=$((guarded + 1)); else unguarded="$unguarded $b"; fi
done
if [ $fail -eq 0 ] && [ $guarded -eq 13 ]; then echo "NS03 PASS" >> "$W/noshell.out"; else echo "NS03 FAIL guarded $guarded of 13:$unguarded" >> "$W/noshell.out"; fi
if [ $fail -eq 0 ] && [ "$before" -eq 299 ]; then echo "NS09 PASS" >> "$W/noshell.out"; else echo "NS09 FAIL $before of 299 earlier expectations" >> "$W/noshell.out"; fi
check 'NS[0-9]{2}' tests/noshell/expected.txt "$W/noshell.out" "no shell"

# dev17: the estate's own tools
before=$passes
echo "== dev17 the estate's own tools"
mkdir "$W/es"; $RUN tests/unit_estate.rex "$W/es" "$HOLD" "$BRIDGE" > "$W/estate.out" 2>&1
if [ $fail -eq 0 ] && [ "$before" -eq 308 ]; then echo "ES09 PASS" >> "$W/estate.out"; else echo "ES09 FAIL $before of 308 earlier expectations" >> "$W/estate.out"; fi
check 'ES[0-9]{2}' tests/estate/expected.txt "$W/estate.out" "the estate's own tools"

# dev18: mail by remote submission to the SMTP MI
before=$passes
echo "== dev18 mail by remote submission to the SMTP MI"
mkdir "$W/rs"; $RUN tests/unit_submit.rex "$W/rs" "$HOLD" "$BRIDGE" > "$W/submit.out" 2>&1
if [ $fail -eq 0 ] && [ "$before" -eq 317 ]; then echo "RS14 PASS" >> "$W/submit.out"; else echo "RS14 FAIL $before of 317 earlier expectations" >> "$W/submit.out"; fi
check 'RS[0-9]{2}' tests/submit/expected.txt "$W/submit.out" "mail by remote submission"

# dev19: Sleeper Hold check B14, stale facts
before=$passes
echo "== dev19 Sleeper Hold check B14: stale facts"
mkdir "$W/fr"; $RUN tests/unit_fresh.rex "$W/fr" "$HOLD" "$BRIDGE" > "$W/fresh.out" 2>&1
if [ $fail -eq 0 ] && [ "$before" -eq 331 ]; then echo "FR10 PASS" >> "$W/fresh.out"; else echo "FR10 FAIL $before of 331 earlier expectations" >> "$W/fresh.out"; fi
check 'FR[0-9]{2}' tests/fresh/expected.txt "$W/fresh.out" "stale facts (B14)"

# dev20: the second-opinion packet carries B14 (dated opinion)
before=$passes
echo "== dev20 dated second opinion (B14 in the packet)"
mkdir "$W/of"; $RUN tests/unit_datedopinion.rex "$W/of" "$HOLD" "$BRIDGE" > "$W/datedopinion.out" 2>&1
if [ $fail -eq 0 ] && [ "$before" -eq 341 ]; then echo "OF10 PASS" >> "$W/datedopinion.out"; else echo "OF10 FAIL $before of 341 earlier expectations" >> "$W/datedopinion.out"; fi
check 'OF[0-9]{2}' tests/datedopinion/expected.txt "$W/datedopinion.out" "dated second opinion (B14)"

# dev21: the Full Nelson consumer test (REQ-00011123).  Full Nelson is on this run's search path only (NL08).
before=$passes
echo "== dev21 Full Nelson consumer test"
FN="$P/oorexx_slam_fullnelson_v0.1-dev9"
REXX_PATH="$REXX_PATH:$FN:$FN/src" $RUN tests/unit_nelson.rex tests/nelson/corpus.tsv > "$W/nelson.out" 2>&1
grep -E '^  (FULL NELSON|MANDATORY|DETECTION|CATEGORY|GATE|CORNERMAN)' "$W/nelson.out" || true
nl02=1
[ "$(git hash-object "$FN/FullNelson.cls")" = 5850de6326cc265cd15883a60fababde48d02f40 ] || nl02=0
[ "$(git hash-object "$FN/src/FullNelsonCore.cls")" = da42c4b3b17bb5b034074a143dbf04ef4d9c3ef8 ] || nl02=0
grep -q '^  FULL NELSON scanner 0.1-dev7 items 51$' "$W/nelson.out" || nl02=0
if [ $nl02 -eq 1 ]; then echo "NL02 PASS" >> "$W/nelson.out"; else echo "NL02 FAIL Full Nelson is not dev9 as published" >> "$W/nelson.out"; fi
named=$(grep -lE 'FullNelson|NelsonAssessment|NelsonScanJob' ./*.cls 2>/dev/null | tr '\n' ' ')
onpath=$(grep -c 'fullnelson' integration.json || true)
if [ -z "$named" ] && [ "$onpath" = "0" ]; then echo "NL08 PASS" >> "$W/nelson.out"; else echo "NL08 FAIL named in: $named; integration.json mentions: $onpath" >> "$W/nelson.out"; fi
if [ $fail -eq 0 ] && [ "$before" -eq 351 ]; then echo "NL10 PASS" >> "$W/nelson.out"; else echo "NL10 FAIL $before of 351 earlier expectations" >> "$W/nelson.out"; fi
check 'NL[0-9]{2}' tests/nelson/expected.txt "$W/nelson.out" "Full Nelson consumer test"

# dev22: outside calls in two halves, identifiers from the request (REQ-00011259 A and B; sealed REQ-00011261)
before=$passes
echo "== dev22 outside calls in two halves, identifiers from the request"
mkdir "$W/as"; $RUN tests/unit_async.rex "$W/as" "$HOLD" "$BRIDGE" > "$W/async.out" 2>&1
if [ $fail -eq 0 ] && [ "$before" -eq 361 ]; then echo "AS12 PASS" >> "$W/async.out"; else echo "AS12 FAIL $before of 361 earlier expectations" >> "$W/async.out"; fi
check 'AS[0-9]{2}' tests/async/expected.txt "$W/async.out" "outside calls in two halves"

# dev23: channel products as plugins (sealed REQ-00013633, REQ-00013667)
before=$passes
echo "== dev23 channel products as plugins"
mkdir "$W/pl"; $RUN tests/unit_plugins.rex "$W/pl" "$HOLD" "$BRIDGE" > "$W/plugins.out" 2>&1
check 'P[LM][0-9]{2}' tests/plugins/expected.txt "$W/plugins.out" "channel products as plugins"
# PV01 (tests/plugins/versions.txt): the 373 before, and the versions (ES08 and G19 check them)
if [ $fail -eq 0 ] && [ "$before" -eq 373 ]; then echo "PV01 PASS" >> "$W/plugins.out"; else echo "PV01 FAIL $before of 373 earlier expectations" >> "$W/plugins.out"; fi
check 'PV[0-9]{2}' tests/plugins/versions.txt "$W/plugins.out" "dev23 versions"

# dev24: the MCP protocol adapter, and the book tool for plugins.book (sealed REQ-00013727)
before=$passes
echo "== dev24 MCP protocol adapter"
sed 's/^- //' tests/mcp/expected.txt > "$W/mcp.expected"
mkdir "$W/mc"; $RUN tests/unit_mcp.rex "$W/mc" "$HOLD" "$BRIDGE" > "$W/mcp.out" 2>&1
check '(PM|MA)[0-9]{2}' "$W/mcp.expected" "$W/mcp.out" "MCP protocol adapter"
echo "== dev24 book tool for plugins.book"
mkdir "$W/bp"; $RUN tests/unit_bookplugins.rex "$W/bp" "$HOLD" "$BRIDGE" > "$W/bookplugins.out" 2>&1
check 'BP[0-9]{2}' tests/bookplugins/expected.txt "$W/bookplugins.out" "book tool for plugins.book"
# PV02 (tests/mcp/versions.txt): the 394 before, and the versions (ES08 and G19 check them)
if [ $fail -eq 0 ] && [ "$before" -eq 394 ] && grep -q "^VERSION CmBookTool 0.1-dev33$" "$W/bookplugins.out"; then echo "PV02 PASS" >> "$W/mcp.out"; else echo "PV02 FAIL $before of 394 earlier expectations" >> "$W/mcp.out"; fi
check 'PV[0-9]{2}' tests/mcp/versions.txt "$W/mcp.out" "dev24 versions"

# dev25: the HTTPS listener and typed plugin answers (sealed REQ-00013745)
before=$passes
echo "== dev25 HTTPS listener"
mkdir "$W/ls"; $RUN tests/unit_listener.rex "$W/ls" "$HOLD" "$BRIDGE" > "$W/listener.out" 2>&1
sh tests/live_listener.sh "$W/ls/pl" "$HOLD/" "$BRIDGE" "$W/ls/tls.crt" "$W/ls/tls.key" >> "$W/listener.out" 2>&1
check '(HL|LV|TV)[0-9]{2}' tests/listener/expected.txt "$W/listener.out" "HTTPS listener and typed answers"
if [ $fail -eq 0 ] && [ "$before" -eq 417 ] && grep -q "^VERSIONS 0.1-dev45 0.1-dev25$" "$W/listener.out" && grep -q "^VERSION CmBookTool 0.1-dev33$" "$W/bookplugins.out"; then echo "PV03 PASS" >> "$W/listener.out"; else echo "PV03 FAIL $before of 417 earlier expectations" >> "$W/listener.out"; fi
check 'PV[0-9]{2}' tests/listener/versions.txt "$W/listener.out" "dev25 versions"
# (PV03's check reads ShCornerman as 0.1-dev26: PV04 supersedes its version words)

# dev26: JSON text read correctly (sealed REQ-00013829; addendum REQ-00013833)
before=$passes
echo "== dev26 JSON text"
cat tests/jsontext/expected.txt tests/jsontext/versions.txt tests/jsontext/addendum.txt > "$W/jsontext.expected"
mkdir "$W/jt"; $RUN tests/unit_jsontext.rex "$W/jt" "$HOLD" "$BRIDGE" > "$W/jsontext.out" 2>&1
check 'JT[0-9]{2}' "$W/jsontext.expected" "$W/jsontext.out" "JSON text"
if [ $fail -eq 0 ] && [ "$before" -eq 440 ] && grep -q "^VERSIONS 0.1-dev45 2026-12-31 0.1-dev26 2026-12-22 0.1-dev25$" "$W/jsontext.out"; then echo "PV04 PASS" >> "$W/jsontext.out"; else echo "PV04 FAIL $before of 440 earlier expectations" >> "$W/jsontext.out"; fi
if grep -q "^VERSION ShOAuth 0.1-dev39 2026-12-24$" "$W/jsontext.out"; then echo "PV05 PASS" >> "$W/jsontext.out"; else echo "PV05 FAIL" >> "$W/jsontext.out"; fi
check 'PV[0-9]{2}' "$W/jsontext.expected" "$W/jsontext.out" "dev26 versions"
# (PV03's and PV04's checks read ShCornerman as 0.1-dev27: PV06 supersedes their version words)

# dev27: the selftest command and the MI manifest (sealed REQ-00013929; addendum REQ-00013941)
before=$passes
echo "== dev27 selftest"
cat tests/selftest/expected.txt tests/selftest/versions.txt tests/selftest/addendum.txt > "$W/selftest.expected"
mkdir "$W/st"; $RUN tests/unit_selftest.rex "$W/st" "$HOLD" "$BRIDGE" > "$W/selftest.out" 2>&1
check 'ST[0-9]{2}' "$W/selftest.expected" "$W/selftest.out" "selftest and MI manifest"
if [ $fail -eq 0 ] && [ "$before" -eq 451 ] && grep -q "^VERSIONS 0.1-dev45 2026-12-31 0.1-dev42 2026-12-26 0.1-dev39 0.1-dev26$" "$W/selftest.out"; then echo "PV06 PASS" >> "$W/selftest.out"; else echo "PV06 FAIL $before of 451 earlier expectations" >> "$W/selftest.out"; fi
check 'PV[0-9]{2}' "$W/selftest.expected" "$W/selftest.out" "dev27 versions"
# (PV03's, PV04's and PV06's checks read ShCornerman and CmSelfTest as 0.1-dev28: PV07 supersedes their version words)

# dev28: mail by SMTP submission, and the test mailer (sealed REQ-00014047)
before=$passes
echo "== dev28 mail by SMTP submission"
cat tests/mailsubmit/expected.txt tests/mailsubmit/outbox.txt tests/mailsubmit/versions.txt > "$W/mailsubmit.expected"
mkdir "$W/sb"; $RUN tests/unit_mailsubmit.rex "$W/sb" "$HOLD" "$BRIDGE" > "$W/mailsubmit.out" 2>&1
check 'SB[0-9]{2}' "$W/mailsubmit.expected" "$W/mailsubmit.out" "mail by SMTP submission"
check 'OB[0-9]{2}' "$W/mailsubmit.expected" "$W/mailsubmit.out" "test mailer"
if [ $fail -eq 0 ] && [ "$before" -eq 464 ] && grep -q "^VERSIONS 0.1-dev45 0.1-dev28 2026-12-22 0.1-dev28 2026-12-22 0.1-dev28 2026-12-22 0.1-dev28 0.1-dev42 0.1-dev41$" "$W/mailsubmit.out"; then echo "PV07 PASS" >> "$W/mailsubmit.out"; else echo "PV07 FAIL $before of 464 earlier expectations" >> "$W/mailsubmit.out"; fi
check 'PV[0-9]{2}' "$W/mailsubmit.expected" "$W/mailsubmit.out" "dev28 versions"
# (the checks of PV03 to PV07 read ShCornerman as 0.1-dev29, and PV06's reads ShOAuth as 0.1-dev29: PV08 supersedes their version words)

# dev29: honest client metadata support, and the manifest's optional line (sealed REQ-00014111)
before=$passes
echo "== dev29 client metadata support"
mkdir "$W/cm"; $RUN tests/unit_clientmeta.rex "$W/cm" "$HOLD" "$BRIDGE" > "$W/clientmeta.out" 2>&1
check 'CM[0-9]{2}' tests/clientmeta/expected.txt "$W/clientmeta.out" "client metadata support"
check 'MF[0-9]{2}' tests/clientmeta/expected.txt "$W/clientmeta.out" "manifest optional line"
if [ $fail -eq 0 ] && [ "$before" -eq 483 ] && grep -q "^VERSIONS 0.1-dev45 0.1-dev39 2026-12-24$" "$W/clientmeta.out"; then echo "PV08 PASS" >> "$W/clientmeta.out"; else echo "PV08 FAIL $before of 483 earlier expectations" >> "$W/clientmeta.out"; fi
check 'PV[0-9]{2}' tests/clientmeta/expected.txt "$W/clientmeta.out" "dev29 versions"
# (the checks of PV03 to PV08 read ShCornerman, CmSelfTest and CmListener as 0.1-dev30: PV09 supersedes their version words)

# dev30: second opinions that reach the provider (sealed REQ-00014147)
before=$passes
echo "== dev30 second opinions, live"
mkdir "$W/ou"; $RUN tests/unit_outside.rex "$W/ou" "$HOLD" "$BRIDGE" > "$W/outside.out" 2>&1
check 'OU[0-9]{2}' tests/outside/expected.txt "$W/outside.out" "second opinions, live"
if [ $fail -eq 0 ] && [ "$before" -eq 488 ] && grep -q "^VERSIONS 0.1-dev45 0.1-dev30 2026-12-23$" "$W/outside.out"; then echo "PV09 PASS" >> "$W/outside.out"; else echo "PV09 FAIL $before of 488 earlier expectations" >> "$W/outside.out"; fi
check 'PV[0-9]{2}' tests/outside/expected.txt "$W/outside.out" "dev30 versions"
# (the checks of PV03 to PV09 read ShCornerman and CmListener as 0.1-dev31: PV10 supersedes their version words)

# dev31: the person's own pages (sealed REQ-00014199)
before=$passes
echo "== dev31 the person's own pages"
mkdir "$W/kp"; $RUN tests/unit_userpages.rex "$W/kp" "$HOLD" "$BRIDGE" > "$W/userpages.out" 2>&1
check 'KP[0-9]{2}' tests/userpages/expected.txt "$W/userpages.out" "the person's own pages"
if [ $fail -eq 0 ] && [ "$before" -eq 506 ] && grep -q "^VERSIONS 0.1-dev45 0.1-dev41 2026-12-25 0.1-dev41 2026-12-25$" "$W/userpages.out"; then echo "PV10 PASS" >> "$W/userpages.out"; else echo "PV10 FAIL $before of 506 earlier expectations" >> "$W/userpages.out"; fi
check 'PV[0-9]{2}' tests/userpages/expected.txt "$W/userpages.out" "dev31 versions"

# dev32: the vendors' own rules (sealed REQ-00014221)
before=$passes
echo "== dev32 the vendors' rules"
mkdir "$W/vr"; $RUN tests/unit_vendorrules.rex "$W/vr" "$HOLD" "$BRIDGE" > "$W/vendorrules.out" 2>&1
check 'VR[0-9]{2}' tests/vendorrules/expected.txt "$W/vendorrules.out" "the vendors' rules"
if [ $fail -eq 0 ] && [ "$before" -eq 520 ] && grep -q "^VERSIONS 0.1-dev45 0.1-dev44 2026-12-28 0.1-dev41 2026-12-25$" "$W/vendorrules.out"; then echo "PV11 PASS" >> "$W/vendorrules.out"; else echo "PV11 FAIL $before of 520 earlier expectations" >> "$W/vendorrules.out"; fi
check 'PV[0-9]{2}' tests/vendorrules/expected.txt "$W/vendorrules.out" "dev32 versions"

# dev33: the usage allowance in WLU, and appending to a file (sealed REQ-00014269)
before=$passes
echo "== dev33 the usage allowance"
mkdir "$W/al"; $RUN tests/unit_allowance.rex "$W/al" "$HOLD" "$BRIDGE" > "$W/allowance.out" 2>&1
check '(AL|AP)[0-9]{2}' tests/allowance/expected.txt "$W/allowance.out" "the usage allowance"
if [ $fail -eq 0 ] && [ "$before" -eq 532 ] && grep -q "^VERSIONS 0.1-dev45 0.1-dev44 2026-12-28 0.1-dev44 2026-12-28 0.1-dev34$" "$W/allowance.out"; then echo "PV12 PASS" >> "$W/allowance.out"; else echo "PV12 FAIL $before of 532 earlier expectations" >> "$W/allowance.out"; fi
check 'PV[0-9]{2}' tests/allowance/expected.txt "$W/allowance.out" "dev33 versions"

# dev34: program keys and plugin doors (sealed REQ-00014301, addenda REQ-00014305, REQ-00014333, REQ-00014335)
before=$passes
echo "== dev34 program keys and plugin doors"
mkdir "$W/pk"; $RUN tests/unit_programs.rex "$W/pk" "$HOLD" "$BRIDGE" > "$W/programs.out" 2>&1
check '(PK|DR)[0-9]{2}' tests/programs/expected.txt "$W/programs.out" "program keys and plugin doors"
if [ $fail -eq 0 ] && [ "$before" -eq 554 ] && grep -q "^VERSIONS 0.1-dev45 0.1-dev44 0.1-dev45 0.1-dev34$" "$W/programs.out"; then echo "PV13 PASS" >> "$W/programs.out"; else echo "PV13 FAIL $before of 554 earlier expectations" >> "$W/programs.out"; fi
check 'PV[0-9]{2}' tests/programs/expected.txt "$W/programs.out" "dev34 versions"
check '(AL20|AP03|AP04)' tests/programs/addendum3.txt "$W/programs.out" "dev33 mends"

# dev35: tools outside the allowance (sealed REQ-00014645)
before=$passes
echo "== dev35 tools outside the allowance"
mkdir "$W/ex"; $RUN tests/unit_exempt.rex "$W/ex" "$HOLD" "$BRIDGE" > "$W/exempt.out" 2>&1
check 'EX[0-9]{2}' tests/exempt/expected.txt "$W/exempt.out" "tools outside the allowance"
if [ $fail -eq 0 ] && [ "$before" -eq 581 ] && grep -q "^VERSIONS 0.1-dev45 0.1-dev45 0.1-dev44$" "$W/exempt.out"; then echo "PV14 PASS" >> "$W/exempt.out"; else echo "PV14 FAIL $before of 581 earlier expectations" >> "$W/exempt.out"; fi
check 'PV[0-9]{2}' tests/exempt/expected.txt "$W/exempt.out" "dev35 versions"

# dev36: a decision may ask an LLM (sealed REQ-00014779)
before=$passes
echo "== dev36 questions to an LLM"
mkdir "$W/qa"; $RUN tests/unit_questions.rex "$W/qa" "$HOLD" "$BRIDGE" > "$W/questions.out" 2>&1
check 'QA[0-9]{2}' tests/questions/expected.txt "$W/questions.out" "questions to an LLM"
if [ $fail -eq 0 ] && [ "$before" -eq 590 ] && grep -q "^VERSIONS 0.1-dev45 0.1-dev45 0.1-dev44 0.1-dev45$" "$W/questions.out"; then echo "PV15 PASS" >> "$W/questions.out"; else echo "PV15 FAIL $before of 590 earlier expectations" >> "$W/questions.out"; fi
check 'PV[0-9]{2}' tests/questions/expected.txt "$W/questions.out" "dev36 versions"

# dev37: quiet connections hold no worker (sealed REQ-00014849)
before=$passes
echo "== dev37 the waiting room, connected programs, /revoke and usage.status"
mkdir "$W/wr"; $RUN tests/unit_waitroom.rex "$W/wr" "$HOLD" "$BRIDGE" > "$W/waitroom.out" 2>&1
check '(WR|CP|RV|UT|SO)[0-9]{2}' tests/waitroom/expected.txt "$W/waitroom.out" "waiting room"
if [ $fail -eq 0 ] && [ "$before" -eq 611 ] && grep -q "^VERSIONS 0.1-dev45 0.1-dev44 0.1-dev41 0.1-dev37$" "$W/waitroom.out"; then echo "PV16 PASS" >> "$W/waitroom.out"; else echo "PV16 FAIL $before of 611 earlier expectations" >> "$W/waitroom.out"; fi
check 'PV[0-9]{2}' tests/waitroom/expected.txt "$W/waitroom.out" "dev37 versions"

# dev38: plugins in their own MI (sealed REQ-00015003, addendum REQ-00015099)
before=$passes
echo "== dev38 plugins in their own MI"
mkdir "$W/om"; $RUN tests/unit_ownmi.rex "$W/om" "$HOLD" "$BRIDGE" > "$W/ownmi.out" 2>&1
check '(OM|OH|OT|SO)[0-9]{2}' tests/ownmi/expected.txt "$W/ownmi.out" "plugins in their own MI"
check 'UC[0-9]{2}' tests/ownmi/addendum1.txt "$W/ownmi.out" "text written by strangers"
if [ $fail -eq 0 ] && [ "$before" -eq 627 ] && grep -q "^VERSIONS 0.1-dev45 0.1-dev45 0.1-dev45 0.1-dev38 0.1-dev44 0.1-dev44$" "$W/ownmi.out"; then echo "PV17 PASS" >> "$W/ownmi.out"; else echo "PV17 FAIL $before of 627 earlier expectations" >> "$W/ownmi.out"; fi
check 'PV[0-9]{2}' tests/ownmi/expected.txt "$W/ownmi.out" "dev38 versions"

# dev39: sign in with Claude (sealed REQ-00015331)
before=$passes
echo "== dev39 sign in with Claude"
mkdir "$W/cl"; $RUN tests/unit_claudesignin.rex "$W/cl" "$HOLD" "$BRIDGE" > "$W/claudesignin.out" 2>&1
check '(CL|CF)[0-9]{2}' tests/claudesignin/expected.txt "$W/claudesignin.out" "sign in with Claude"
if [ $fail -eq 0 ] && [ "$before" -eq 659 ] && grep -q "^VERSIONS 0.1-dev45 0.1-dev39 0.1-dev39 0.1-dev44 0.1-dev39 0.1-dev39$" "$W/claudesignin.out"; then echo "PV18 PASS" >> "$W/claudesignin.out"; else echo "PV18 FAIL $before of 659 earlier expectations" >> "$W/claudesignin.out"; fi
check 'PV[0-9]{2}' tests/claudesignin/expected.txt "$W/claudesignin.out" "dev39 versions"

# dev40: a person's yes or no to what waits in a plugin (sealed REQ-00015417)
before=$passes
echo "== dev40 a person's yes or no"
mkdir "$W/yn"; $RUN tests/unit_approvals.rex "$W/yn" "$HOLD" "$BRIDGE" > "$W/approvals.out" 2>&1
check 'YN[0-9]{2}' tests/approvals/expected.txt "$W/approvals.out" "a person's yes or no"
if [ $fail -eq 0 ] && [ "$before" -eq 682 ] && grep -q "^VERSIONS 0.1-dev45 0.1-dev42 0.1-dev45 0.1-dev43 0.1-dev44 0.1-dev44$" "$W/approvals.out"; then echo "PV19 PASS" >> "$W/approvals.out"; else echo "PV19 FAIL $before of 682 earlier expectations" >> "$W/approvals.out"; fi
check 'PV[0-9]{2}' tests/approvals/expected.txt "$W/approvals.out" "dev40 versions"

# dev41: a customer's own Claude organization pays (sealed REQ-00015451)
before=$passes
echo "== dev41 who pays"
mkdir "$W/lb"; $RUN tests/unit_linked.rex "$W/lb" "$HOLD" "$BRIDGE" > "$W/linked.out" 2>&1
check 'LB[0-9]{2}' tests/linked/expected.txt "$W/linked.out" "a customer's own organization pays"
if [ $fail -eq 0 ] && [ "$before" -eq 701 ] && grep -q "^VERSIONS 0.1-dev45 0.1-dev41 0.1-dev41 0.1-dev44 0.1-dev41 0.1-dev44 0.1-dev45$" "$W/linked.out"; then echo "PV20 PASS" >> "$W/linked.out"; else echo "PV20 FAIL $before of 701 earlier expectations" >> "$W/linked.out"; fi
check 'PV[0-9]{2}' tests/linked/expected.txt "$W/linked.out" "dev41 versions"

# dev42: what a plugin needs to carry a lasting, testable job (sealed REQ-00015541, addendum REQ-00015545)
before=$passes
echo "== dev42 a plugin uses another's tool, the core's mark, a decision, and data that goes with its owner"
mkdir "$W/ut"; $RUN tests/unit_usetool.rex "$W/ut" "$HOLD" "$BRIDGE" > "$W/usetool.out" 2>&1
cat tests/usetool/expected.txt tests/usetool/addendum1.txt tests/usetool/addendum2.txt > "$W/usetool.exp"
check '(PT|SL|DC|PD|WD)[0-9]{2}' "$W/usetool.exp" "$W/usetool.out" "tools, marks, decisions, owner's data"
if [ $fail -eq 0 ] && [ "$before" -eq 724 ] && grep -q "^VERSIONS 0.1-dev45 0.1-dev43 0.1-dev45 0.1-dev45 0.1-dev45 0.1-dev45 0.1-dev42 0.1-dev44$" "$W/usetool.out"; then echo "PV21 PASS" >> "$W/usetool.out"; else echo "PV21 FAIL $before of 724 earlier expectations" >> "$W/usetool.out"; fi
check 'PV[0-9]{2}' tests/usetool/expected.txt "$W/usetool.out" "dev42 versions"
# dev45 (PV24, tests/usetool/addendum2.txt): the classes that were changed answer 0.1-dev45; the line above has read the same VERSIONS
if [ $fail -eq 0 ] && grep -q "^VERSIONS 0.1-dev45 0.1-dev43 0.1-dev45 0.1-dev45 0.1-dev45 0.1-dev45 0.1-dev42 0.1-dev44$" "$W/usetool.out"; then echo "PV24 PASS" > "$W/pv24.out"; else echo "PV24 FAIL" > "$W/pv24.out"; fi
check 'PV24' tests/usetool/addendum2.txt "$W/pv24.out" "dev45 versions"

# dev43: an export in its own house, a plugin's page, a word before the host stops (sealed REQ-00015803, with an addendum)
before=$passes
echo "== dev43 exports, a plugin's page, the host's last word"
mkdir "$W/pg"; $RUN tests/unit_pages.rex "$W/pg" "$HOLD" "$BRIDGE" > "$W/pages.out" 2>&1
grep '^NOTE' "$W/pages.out"
grep -v '^PG14 ' tests/pages/expected.txt > "$W/pages.exp"      # run by hand: tests/pages/addendum1.txt
check '(EX|PG|HS)[0-9]{2}' "$W/pages.exp" "$W/pages.out" "exports, pages, last word"
if [ $fail -eq 0 ] && [ "$before" -eq 752 ] && grep -q "^VERSIONS 0.1-dev45 0.1-dev45 0.1-dev45 0.1-dev44 0.1-dev44 0.1-dev43$" "$W/pages.out"; then echo "PV22 PASS" >> "$W/pages.out"; else echo "PV22 FAIL $before of 752 earlier expectations" >> "$W/pages.out"; fi
check 'PV[0-9]{2}' tests/pages/expected.txt "$W/pages.out" "dev43 versions"
# (PV03 to PV11 read ShCornerman as 0.1-dev33, and the classes that dev33 changed by their new versions)
# (PV10 reads ShCornerman as 0.1-dev32: PV11 supersedes its version word)

# dev44: what the log says about an error (tests/faults; asked for by the cornerman-teach chat, REQ-00016417)
before=$passes
echo "== dev44 errors in the log"
mkdir "$W/fl"; $RUN tests/unit_faults.rex "$W/fl" "$HOLD" "$BRIDGE" > "$W/faults.out" 2>&1
grep '^FL04 ' "$W/ownmi.out" >> "$W/faults.out"
check 'FL[0-9]{2}' tests/faults/expected.txt "$W/faults.out" "errors in the log"
if [ $fail -eq 0 ] && [ "$before" -eq 776 ] && grep -q "^VERSIONS 0.1-dev45 0.1-dev44 0.1-dev44 0.1-dev44 0.1-dev44 0.1-dev44$" "$W/faults.out"; then echo "PV23 PASS" >> "$W/faults.out"; else echo "PV23 FAIL $before of 776 earlier expectations" >> "$W/faults.out"; fi
check 'PV[0-9]{2}' tests/faults/versions.txt "$W/faults.out" "dev44 versions"

echo "== gate: every class answers its own module_version and module_lastChanged"
rexx tests/module_versions.rex "$here" > "$W/mv.out" 2>&1
cat "$W/mv.out"
grep -q '^MV PASS' "$W/mv.out" || fail=1

cat "$W/signin.out" "$W/grid.out" "$W/policy.out" "$W/fronted.out" "$W/oauth.out" "$W/secured.out" "$W/files.out" "$W/admin.out" "$W/doors.out" "$W/services.out" "$W/books.out" "$W/nodebooks.out" "$W/sovereign.out" "$W/mail.out" "$W/keys.out" "$W/noshell.out" "$W/estate.out" "$W/submit.out" "$W/fresh.out" "$W/datedopinion.out" "$W/nelson.out" "$W/async.out" "$W/plugins.out" "$W/mcp.out" "$W/bookplugins.out" "$W/listener.out" "$W/jsontext.out" "$W/selftest.out" "$W/mailsubmit.out" "$W/clientmeta.out" "$W/outside.out" "$W/userpages.out" | grep -E '^(P[LMV][0-9]{2}|S[BT][0-9]{2}|OB[0-9]{2}|CM[0-9]{2}|MF[0-9]{2}|OU[0-9]{2}|KP[0-9]{2}|JT[0-9]{2}|HL[0-9]{2}|LV[0-9]{2}|TV[0-9]{2}|MA[0-9]{2}|BP[0-9]{2}|AS[0-9]{2}|NL[0-9]{2}|OF[0-9]{2}|[SGPARUZTFO][0-9]{2}|CS[0-9]{2}|FS[0-9]{2}|AD[0-9]{2}|ZN[0-9]{2}|DZ[0-9]{2}|SV[0-9]{2}|BK[0-9]{2}|NB[0-9]{2}|SN[0-9]{2}|ML[0-9]{2}|KY[0-9]{2}|NS[0-9]{2}|ES[0-9]{2}|RS[0-9]{2}|FR[0-9]{2}) (PASS|FAIL)'
[ $fail -eq 0 ] && echo "ALL PASS" || echo "SOME FAILED"
exit $fail
