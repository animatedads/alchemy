/* fold_expect.rex - a fold job run straight through in one process, with
 * no nodes, pairs or failures: what an estate.fold plan must give.
 *   rexx fold_expect.rex <file> <package> <class> <rows> [headerLines]
 * prints: EXPECT <steps> <report>
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.5).  10 Dec 2026.
 */
parse arg file package className rows header .
if header == "" then header = 0
s = .stream~new(file)
data = s~charIn(1, s~chars)
s~close
do header
  data = data~substr(data~pos("0a"x) + 1)
end
pkg = .context~package~loadPackage(package)
job = pkg~findClass(className)~new(data, rows)
total = job~zero
do k = 1 to job~steps
  total = job~add(total, job~compute(k))
end
say "EXPECT" job~steps job~report(total)
