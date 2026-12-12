/* Exercise the actual Grid JOB class outside the grid first. */
data=""
do i = 1 to 120
  if i // 2 = 0 then station="17"
  else station="21"
  data ||= station i || x2c("0A")
end
job=.ColumnarJob~new(data,5)
total=job~zero
do i = 1 to job~steps
  total=job~add(total,job~compute(i))
end
if total \= "60 3660" then do
  say "FAIL estate column JOB" total
  exit 1
end
say "PASS columnar estate JOB" job~report(total)
exit 0
::requires "ColumnarJob.cls"
