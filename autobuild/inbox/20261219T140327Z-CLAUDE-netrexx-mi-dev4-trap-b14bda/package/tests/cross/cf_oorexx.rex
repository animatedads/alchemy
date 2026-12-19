/* cf_oorexx.rex CSV ROWS -- CustomerFile.cls (rexxos_grid_emulator examples) over a whole customer file.
   Architecture: Tom Dyer.  Coding: Claude (Opus 5.5), 18 Dec 2026. */
parse arg csv rows .
text=charin(csv, 1, chars(csv)); call charout csv
body=substr(text, pos("0a"x, text)+1)
cf=.CustomerFile~new(body, rows)
total=cf~zero
do k=1 to cf~steps
  v=cf~compute(k); say "BLOCK" k v; total=cf~add(total, v)
end
say "TOTAL" total
::requires "CustomerFile.cls"
