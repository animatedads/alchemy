#!/bin/sh
# Architecture: Tom Dyer. Code: Claude (Opus 5.6), 29 Dec 2026.
set -e
cd "$(dirname "$0")"
rexx tests/check_module_version.rex
rexx tests/check_pitfalls.rex
rexx tests/test_domain.rex
rexx tests/test_bin.rex
rexx tests/test_password.rex
rexx tests/test_rights.rex
rexx tests/test_network.rex
rexx tests/test_cmdlets.rex
rexx demo_ad.rex > /dev/null
# in a Steel Cage, with the cage's own environment
AD_HOME=$PWD; export AD_HOME; . bin/env.sh; . "$CAGE_HOME/bin/env.sh"; REXX_PATH=$REXX_PATH:$AD_HOME/tests
rexx tests/check_classes.rex
rexx tests/check_clash.rex
T=$(mktemp -d); chmod 777 "$T"; trap 'rm -rf "$T"' EXIT
SEAL="sh $CAGE_HOME/bin/sealed.sh"; $SEAL true 2>/dev/null || { SEAL=""; echo "NOT SEALED: this system does not allow it"; }
$SEAL rexx "$AD_HOME/tests/test_cage.rex" "$AD_HOME/models/ad.cage" "$T"
$SEAL rexx "$AD_HOME/tests/test_undo.rex" "$AD_HOME/models/ad.cage" "$T"
$SEAL rexx "$AD_HOME/tests/test_secret.rex" "$AD_HOME/models/ad.cage" "$T"
$SEAL rexx "$AD_HOME/tests/test_desk.rex" "$AD_HOME/models/ad.cage" "$T"
$SEAL rexx "$AD_HOME/tests/test_diag.rex" "$AD_HOME/models/ad.cage" "$T"
$SEAL rexx "$AD_HOME/tests/test_time.rex" "$AD_HOME/models/ad.cage" "$T"
$SEAL rexx "$AD_HOME/tests/test_sites.rex" "$AD_HOME/models/ad.cage" "$T"
$SEAL rexx "$AD_HOME/tests/test_trust.rex" "$AD_HOME/models/adtrust.cage" "$T"
$SEAL rexx "$AD_HOME/tests/test_forest.rex" "$AD_HOME/models/adforest.cage" "$T"
$SEAL rexx "$AD_HOME/tests/test_policy.rex" "$AD_HOME/models/ad.cage" "$T"
$SEAL rexx "$AD_HOME/tests/test_branch.rex" "$AD_HOME/models/adbranch.cage" "$T"
$SEAL rexx "$AD_HOME/tests/test_remote.rex" "$AD_HOME/models/ad.cage" "$T"
$SEAL rexx "$AD_HOME/tests/test_audit.rex" "$AD_HOME/models/adaudit.cage" "$T"
$SEAL rexx "$AD_HOME/tests/test_script.rex" "$AD_HOME/models/adscripts.cage" "$T"
$SEAL rexx "$AD_HOME/tests/test_pki.rex" "$AD_HOME/models/adpki.cage" "$T"
$SEAL rexx "$AD_HOME/tests/test_sql.rex" "$AD_HOME/models/adsql.cage" "$T"
$SEAL rexx "$AD_HOME/tests/test_sqlrights.rex" "$AD_HOME/models/adsql.cage" "$T"
$SEAL rexx "$AD_HOME/tests/test_groups.rex" "$AD_HOME/models/adforest.cage" "$T"
$SEAL rexx "$AD_HOME/tests/test_memberlog.rex" "$AD_HOME/models/adsql.cage" "$T"
$SEAL rexx "$AD_HOME/tests/test_managed.rex" "$AD_HOME/models/adsql.cage" "$T"
$SEAL rexx "$AD_HOME/tests/test_sources.rex" "$AD_HOME/models/adaudit.cage" "$T"
$SEAL rexx "$AD_HOME/tests/test_hygiene.rex" "$AD_HOME/models/ad.cage" "$T"
$SEAL rexx "$AD_HOME/tests/test_lastlogon.rex" "$AD_HOME/models/ad.cage" "$T"
$SEAL rexx "$AD_HOME/tests/test_netcmd.rex" "$AD_HOME/models/ad.cage" "$T"
$SEAL rexx "$AD_HOME/tests/test_dstools.rex" "$AD_HOME/models/ad.cage" "$T"
$SEAL rexx "$AD_HOME/tests/test_exchange.rex" "$AD_HOME/models/ad.cage" "$T"
$SEAL rexx "$AD_HOME/tests/test_laps.rex" "$AD_HOME/models/ad.cage" "$T"
$SEAL rexx "$AD_HOME/tests/test_limits.rex" "$AD_HOME/models/adweb.cage" "$T"
$SEAL rexx "$AD_HOME/tests/test_wall.rex" "$AD_HOME/models/ad.cage" "$T"
$SEAL rexx "$AD_HOME/tests/test_gpwall.rex" "$AD_HOME/models/adweb.cage" "$T"
$SEAL rexx "$AD_HOME/tests/test_sqlnet.rex" "$AD_HOME/models/adsqlnet.cage" "$T"
$SEAL rexx "$AD_HOME/tests/test_deleg.rex" "$AD_HOME/models/adsql.cage" "$T"
$SEAL rexx "$AD_HOME/tests/test_protect.rex" "$AD_HOME/models/adsql.cage" "$T"
$SEAL rexx "$AD_HOME/tests/test_web.rex" "$AD_HOME/models/adweb.cage" "$T"
$SEAL rexx "$AD_HOME/tests/test_webhop.rex" "$AD_HOME/models/adweb.cage" "$T"
$SEAL rexx "$AD_HOME/tests/test_readme.rex" "$AD_HOME/models/ad.cage" "$T"
$SEAL rexx "$AD_HOME/tests/test_dotnet.rex" "$AD_HOME/models/addotnet.cage" "$T"
$SEAL rexx "$AD_HOME/tests/test_place.rex" "$AD_HOME/models/ad.cage" "$T"
$SEAL rexx "$AD_HOME/tests/test_pair.rex" "$AD_HOME/models/adpair.cage" "$T"
$SEAL rexx "$AD_HOME/tests/test_cloud.rex" "$AD_HOME/models/adcloud.cage" "$T"
printf 'HQPC: logon priya Winter-2026x\nDC2: status\nquit\n' | $SEAL rexx "$CAGE_HOME/bin/console.rex" "$AD_HOME/models/ad.cage" "$T" > "$T/console.txt"
grep -q "Signed in as priya by DC1" "$T/console.txt"
echo "PASS console: it answers, and it ends"
echo "PASS all"
