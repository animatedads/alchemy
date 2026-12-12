/* Same class contract the Grid emulator loads into an MI. */
s = .Stream~new('examples/pdf_escape_cases.txt')
if s~open('read') \== 'READY:' then exit 2
data = s~charin(1, s~chars)
s~close
job = .PdfEscapeJob~new(data, 2)
if job~steps <> 3 then exit 3
total = job~zero
do k = 1 to job~steps
  total = job~add(total, job~compute(k))
end
if total <> 6 then exit 4
if job~report(total) \== 'PDF-ESCAPE-CHECK count=6' then exit 5
say 'PASS emulator job contract 6 cases'
::requires 'PdfEscapeJob.cls'
