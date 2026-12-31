#!/bin/sh
# run-oodsuite.sh -- ooDialog/WASM's suite (its tools/oodsuite.sh, the same groups and trees)
# with native ooRexx behind a browser page.  Architecture: Tom Dyer.  Coding: Claude (Fable 5.2).
# usage: run-oodsuite.sh OODIALOG_WASM_DIR HOSTTEST LIBS HOME PAGE [LOG]
# The printing group is left out (it needs the PDF kit directory).
W=$1; HOST=$2; LIBS=$3; OODHOME=$4; PAGE=$5; LOG=${6:-/tmp/oodsuite-native.log}
HERE=$(cd "$(dirname "$0")" && pwd)
cd "$W" || exit 2
E=upstream/examples
: > "$LOG"
group() {   # group NAME TREE TESTS...
  name=$1; tree=$2; shift 2
  echo "oodsuite: running $name"
  if [ -n "$tree" ]; then python3 "$HERE/oodtest_native.py" --host "$HOST" --libs "$LIBS" --home "$OODHOME" --page "$PAGE" --tree "$tree" "$@" >> "$LOG" 2>&1
  else python3 "$HERE/oodtest_native.py" --host "$HOST" --libs "$LIBS" --home "$OODHOME" --page "$PAGE" "$@" >> "$LOG" 2>&1; fi
  echo "oodsuite: $name: $(grep -a 'summary:' "$LOG" | tail -1 | sed 's/.*summary: //')"
}
group "own tests and upstream samples" $E $(ls tests/t*.rex | grep -v _oopaint) tests/up/*.rex tests/designer/*.rex
group "ooPaint demo" demos/oopaint tests/t42_oopaint.rex tests/t43_oopaint_tools.rex tests/t53_oopaint_view.rex tests/t54_oopaint_sketch.rex tests/t55_oopaint_drop.rex tests/t56_oopaint_new.rex
group "games: the game core in a dialog" ../oodialog-games ../oodialog-games/tests/ood/cc01_frame.rex ../oodialog-games/tests/ood/cc02_play.rex
group "flow chart control" ../oodialog-flowchart ../oodialog-flowchart/tests/ood/fc01_chart.rex ../oodialog-flowchart/tests/ood/fc02_flowdemo.rex ../oodialog-flowchart/tests/ood/fc03_slamwatch.rex ../oodialog-flowchart/tests/ood/fc04_edit.rex ../oodialog-flowchart/tests/ood/fc05_keys.rex ../oodialog-flowchart/tests/ood/fc06_db.rex ../oodialog-flowchart/tests/ood/fc07_dbdemo.rex ../oodialog-flowchart/tests/ood/fc08_watch.rex
group "tutorial" $E/tutorial tests/up2/*.rex
group "binary resources, demo" "" tests/res/t07_resdialog_binary.rex tests/res/t36_resimage.rex tests/demo/calckeys.rex
group "property sheets and tabs" $E/propertySheet.tabControls tests/up3/ticketWizard.rex tests/up9/oodListViews.rex tests/up11/*.rex tests/up12/*.rex
group "mouse" $E/mouse tests/up4/*.rex
group "list-view editing" $E/controls/ListView/subitem.editing tests/up5/*.rex
group "month calendar 1" $E/simple tests/up6/SimpleMonthCalendar.rex
group "month calendar 2" $E/controls tests/up6/PaidHolidays.rex
group "ResizingAdmin" $E/resizableDialogs/ResizingAdmin tests/up7/*.rex
group "tool tips" $E/controls/ToolTip tests/up8/*.rex
group "custom draw, list-view" $E/controls/ListView tests/up10/customDrawListview.rex
group "custom draw, tree-view" $E/controls/TreeView tests/up10/treeViewCustomDraw.rex
group "dialog resizing" $E/resizableDialogs/DialogAreaU tests/up14/*.rex
group "tool bar customizing" $E/controls/ToolBar tests/up17/*.rex
group "ooRexxTry (winsystm.cls, SysIni)" $E/ooRexxTry tests/up18/*.rex
group "date and time pickers" $E/controls tests/up13/*.rex
group "upstream samples fixed in r13953" $E tests/up16/*.rex
group "empty menu bars" $E/menus tests/up15/BinaryMenuBar.rex
group "image buttons" $E/examples tests/up15/imageButton.rex
passed=$(grep -a 'summary:' "$LOG" | awk '{p += $3} END {print p + 0}')
failed=$(grep -a 'summary:' "$LOG" | awk '{f += $5} END {print f + 0}')
grep -a '^oodtest: FAIL\|STEP FAILED' "$LOG" | cut -c1-200
echo "oodsuite: $passed passed, $failed failed, of $((passed + failed)); log $LOG"
[ "$failed" -eq 0 ] && [ "$passed" -gt 0 ]
