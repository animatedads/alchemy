#!/bin/sh
# The short suite for Autobuild, at most about three minutes: the rights first,
# then one test of each main part. The whole suite is run_tests.sh; it runs
# before each version is sent (desk.sh release), and its result stands in the
# README. Ruled by lane clarify, REQ-00018407.
# Architecture: Tom Dyer. Code: Claude (Opus 5.6), 1 Jan 2027.
set -e
cd "$(dirname "$0")"
rexx tests/check_module_version.rex
rexx tests/check_pitfalls.rex
rexx tests/test_rights.rex
rexx tests/test_domain.rex
rexx tests/test_password.rex
rexx tests/test_bin.rex
AD_HOME=$PWD; export AD_HOME; . bin/env.sh; . "$CAGE_HOME/bin/env.sh"; REXX_PATH=$REXX_PATH:$AD_HOME/tests
rexx tests/check_classes.rex
T=$(mktemp -d); chmod 777 "$T"; trap 'rm -rf "$T"' EXIT
SEAL="sh $CAGE_HOME/bin/sealed.sh"; $SEAL true 2>/dev/null || { SEAL=""; echo "NOT SEALED: this system does not allow it"; }
# who gets at what
$SEAL rexx "$AD_HOME/tests/test_sqlrights.rex" "$AD_HOME/models/adsql.cage" "$T"
$SEAL rexx "$AD_HOME/tests/test_groups.rex" "$AD_HOME/models/adforest.cage" "$T"
# one of each main part: cmdlets, cage, scripts, certificates, time, logs, .NET with SQL, web with SQL
rexx tests/test_cmdlets.rex
$SEAL rexx "$AD_HOME/tests/test_cage.rex" "$AD_HOME/models/ad.cage" "$T"
$SEAL rexx "$AD_HOME/tests/test_script.rex" "$AD_HOME/models/adscripts.cage" "$T"
$SEAL rexx "$AD_HOME/tests/test_pki.rex" "$AD_HOME/models/adpki.cage" "$T"
$SEAL rexx "$AD_HOME/tests/test_time.rex" "$AD_HOME/models/ad.cage" "$T"
$SEAL rexx "$AD_HOME/tests/test_memberlog.rex" "$AD_HOME/models/adsql.cage" "$T"
$SEAL rexx "$AD_HOME/tests/test_sqlnet.rex" "$AD_HOME/models/adsqlnet.cage" "$T"
$SEAL rexx "$AD_HOME/tests/test_webhop.rex" "$AD_HOME/models/adweb.cage" "$T"
echo "PASS short"
