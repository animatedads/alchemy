/* ours_au.rex -- for judge_au.py: codes and countries on standard input; status | general rate | lower rates | additional duty. Code: Claude (Opus 5.6), 2027-01-01. */
parse arg day .; m = .TariffMeasures~new(.TariffBook~ofPlace("AU", .false)); in = .stdin
do while in~lines > 0
  parse value in~lineIn with c k .; if c == "" then iterate; r = m~details(c, "IMPORT", k, day); g = ""; l = ""; e = ""
  do z over r["duties"]; g = g || z["duty"]; end; do z over r["lower"]; l = l || z["duty"]";"; end; do z over r["extra"]; e = e || z["duty"]; end; say r["status"]"|"g"|"l"|"e
end
::requires "TariffMeasures.cls"
