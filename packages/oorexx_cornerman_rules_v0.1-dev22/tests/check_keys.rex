/* check_keys.rex -- in a customer's store each kind of record has a key prefix of its own, written
 *  by one class. Kept cases once took "C|", which RulesService had already.
 *  Architecture: Tom Dyer. Code: Claude (Opus 5.6), 2026-12-24. */
own = .directory~new; bad = ""; say_ = 0
call SysFileTree "Rules*.cls", "f.", "FO"
do i = 1 to f.0
  n = filespec("N", f.i); s = .stream~new(f.i); do l over s~arrayIn
    at = 1; do forever                                    /* put("X|" and save("X|" : who writes it */
      a = l~pos('save("', at); b = l~pos('put("', at); if a = 0 | (b > 0 & b < a) then a = b; if a = 0 then leave; at = a + 4
      p = l~substr(l~pos('"', a) + 1, 6); parse var p p "|" r; if p~length > 3 | p~verify("ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789") > 0 | l~substr(l~pos('"', a) + 1 + p~length, 1) \== "|" then iterate
      say_ = say_ + 1; if own~hasIndex(p) then if \own[p]~hasItem(n) then own[p]~append(n); if \own~hasIndex(p) then own[p] = .array~of(n)
    end
  end; s~close
end
/* V|NUMBER is a review and V|NAME|VERSION a declaration: a review number is checked to be one */
do p over own~allIndexes~sort; if own[p]~items > 1 & p \== "V" then bad = bad p || "|" "in" own[p]~makeString("L", " and"); end
if bad == "" & own~items > 12 then do; say "PASS check_keys:" own~items "prefixes," say_ "writes"; exit 0; end
say "FAIL check_keys:" bad own~items; exit 1
