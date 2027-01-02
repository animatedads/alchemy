#!/bin/sh
# run_tests.sh - Architecture: Tom Dyer.  Code: Claude (Opus 5.6).
cd "$(dirname "$0")" || exit 2
bad=0
rexx tests/test_platform.rex || bad=1
rexx tests/test_paths.rex || bad=1
rexx tests/test_dds.rex || bad=1
rexx tests/test_logical.rex || bad=1
rexx tests/test_printer.rex || bad=1
rexx tests/test_text.rex || bad=1
rexx tests/test_hardware.rex || bad=1
rexx tests/test_apis.rex || bad=1
rexx tests/test_s36.rex || bad=1
rexx tests/test_powerha.rex || bad=1
rexx tests/test_splitbrain.rex || bad=1
rexx tests/test_cics.rex || bad=1
rexx tests/test_cobol.rex || bad=1
rexx tests/test_source.rex || bad=1
rexx tests/test_modules.rex || bad=1
rexx tests/test_pli.rex || bad=1
rexx tests/test_ifs.rex || bad=1
rexx tests/test_characters.rex || bad=1
rexx tests/test_pase.rex || bad=1
rexx tests/test_pasefiles.rex || bad=1
rexx tests/test_terminal.rex || bad=1
rexx tests/test_doors.rex || bad=1
rexx tests/test_lab.rex || bad=1
rexx tests/test_wire.rex || bad=1
rexx tests/test_cloud.rex || bad=1
rexx tests/test_snmp.rex || bad=1
rexx tests/test_imap.rex || bad=1
rexx tests/test_services.rex || bad=1
rexx tests/test_host.rex || bad=1
rexx tests/test_twinservers.rex || bad=1
rexx tests/test_save.rex || bad=1
rexx tests/test_session.rex || bad=1
rexx tests/test_network.rex || bad=1
rexx tests/test_3270.rex || bad=1
rexx tests/test_limits.rex || bad=1
rexx tests/test_graphics.rex || bad=1
rexx tests/test_ftp.rex || bad=1
rexx tests/test_mq.rex || bad=1
rexx tests/test_locks.rex || bad=1
rexx tests/test_commander.rex || bad=1
rexx tests/test_journal.rex || bad=1
rexx tests/test_savepoint.rex || bad=1
rexx tests/test_query.rex || bad=1
rexx tests/test_sqlwork.rex || bad=1
rexx tests/test_sqltables.rex || bad=1
rexx tests/test_sqlrows.rex || bad=1
rexx tests/test_sqlwindows.rex || bad=1
rexx tests/test_sqlscalar.rex || bad=1
rexx tests/test_dates.rex || bad=1
rexx tests/test_null.rex || bad=1
rexx tests/test_everyday.rex || bad=1
rexx tests/test_jobstream.rex || bad=1
rexx tests/test_copy.rex || bad=1
rexx tests/test_powerloss.rex || bad=1
rexx tests/test_strsql.rex || bad=1
rexx tests/test_rexx.rex || bad=1
rexx tests/test_http.rex || bad=1
rexx tests/test_rest.rex || bad=1
rexx tests/test_schedule.rex || bad=1
rexx tests/test_qsh.rex || bad=1
rexx tests/test_history.rex || bad=1
rexx tests/test_recovery.rex || bad=1
rexx tests/test_pub400.rex || bad=1
rexx tests/test_storage.rex || bad=1
rexx tests/test_office.rex || bad=1
rexx tests/test_crypto.rex || bad=1
# the command itself, as README.md shows it
W=$(mktemp -d); rexx as400.rex "$W/sys" attach examples/SHOP >/dev/null || bad=1
if rexx as400.rex "$W/sys" run "CHGCURLIB SHOP" "CALL STOCKRUN" "DSPSPLF 1" "RUNSQL SQL('SELECT ITEM FROM STOCK WHERE ONHAND > 5000')" > "$W/out" && grep -q "1,224.75" "$W/out" && grep -q WASHER "$W/out"; then echo "the command as400.rex works"; else echo "FAILED the command as400.rex"; cat "$W/out"; bad=1; fi
printf 'USER=QUSER\nDSPSYSVAL QCCSID\nF3\nF3\n' | rexx as400.rex "$W/sys" screen > "$W/out"; if grep -q "QCCSID = 37" "$W/out"; then echo "its screen works"; else echo "FAILED its screen"; tail -30 "$W/out"; bad=1; fi
if rexx examples/growth.rex "$W/growth.svg" > "$W/out" && [ "$(wc -c < "$W/growth.svg")" -gt 5000 ]; then echo "examples/growth.rex works"; else echo "FAILED examples/growth.rex"; cat "$W/out"; bad=1; fi
rexx as400.rex "$W/pr" attach examples/PRINTER >/dev/null || bad=1
if rexx as400.rex "$W/pr" run "CHGCURLIB PRINTER" "RUNSQL SQL('INSERT INTO STOCK VALUES(''A1'', ''Washer'', 7, 1.50)')" "CALL STOCKP" > "$W/out" && rexx as400.rex "$W/pr" paper 1 "$W/p.svg" >> "$W/out" && grep -q "order more" "$W/p.svg"; then echo "examples/PRINTER prints, and its paper is drawn"; else echo "FAILED examples/PRINTER"; cat "$W/out"; bad=1; fi
rexx as400.rex "$W/dq" attach examples/QUEUES >/dev/null || bad=1
if rexx as400.rex "$W/dq" run "CRTDTAQ QUEUES/ASK MAXLEN(80)" "CRTDTAQ QUEUES/ANSWER MAXLEN(80)" "CHGCURLIB QUEUES" "SBMJOB CMD(CALL ECHO) JOB(ECHO)" "CALL ASKS" > "$W/out" && grep -q "HELLO.*I heard you" "$W/out"; then echo "examples/QUEUES: two jobs talk, works"; else echo "FAILED examples/QUEUES"; cat "$W/out"; bad=1; fi
rexx as400.rex "$W/s36" attach examples/S36/LISTCUST.rpg QGPL >/dev/null && rexx as400.rex "$W/s36" run "CRTSRCPF QS36PRC" >/dev/null && rexx as400.rex "$W/s36" source examples/S36/DAILY.ocl QGPL/QS36PRC >/dev/null || bad=1
if rexx as400.rex "$W/s36" run "STRS36" "CRTPF FILE(QS36F/CUSTMAST) RCDLEN(32)" "RUNSQL SQL('INSERT INTO QS36F/CUSTMAST VALUES (''ASMITH 00010'')')" "DAILY" "DSPSPLF 1" > "$W/out" && grep -q "CUSTMAST LISTED" "$W/out" && grep -q "SMITH.*10" "$W/out"; then echo "examples/S36: a procedure of OCL works"; else echo "FAILED examples/S36"; cat "$W/out"; bad=1; fi
if sh examples/CICS/make.sh "$W/cics" >/dev/null && printf 'USER=QSECOFR\nCMDLINE=STRCICS SAMP\nCMDLINE=STRCICSUSR SAMP\nTRAN=ACCT\nID=10001\nF3\nTRAN=CESF\nF3\n' | rexx as400.rex "$W/cics" screen > "$W/out" && grep -q "Smith" "$W/out" && grep -q "Good bye" "$W/out"; then echo "examples/CICS: a transaction works"; else echo "FAILED examples/CICS"; cat "$W/out"; bad=1; fi
rm -rf "$W"
exit $bad
