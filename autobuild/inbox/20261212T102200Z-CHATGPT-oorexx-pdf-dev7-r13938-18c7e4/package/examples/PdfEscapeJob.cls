/* Deterministic PDF literal encoding job for the Alchemy Grid emulator.
   No filesystem writes, external effects, host clocks, or mutable shared state.
   Architecture: Tom Dyer. Coding: ChatGPT (GPT-6), 2026-12-12. */
::class PdfEscapeJob public
::method init
  expose values rows
  use strict arg data, rows
  if rows < 1 then raise syntax 88.900 array('rows must be positive')
  values = .Array~new
  do entry over data~makeArray('0a'x)
    entry = strip(entry, 'T', '0d'x)
    if entry == '' then iterate
    values~append(entry)
  end
::method steps
  expose values rows
  return (values~items + rows - 1) % rows
::method zero
  return 0
::method add
  use strict arg a, b
  return a + b
::method compute
  expose values rows
  use strict arg k
  count = 0
  do i = (k - 1) * rows + 1 to min(k * rows, values~items)
    value = values[i]
    expected = ''
    do j = 1 to length(value)
      ch = substr(value, j, 1)
      select
        when ch == '\' then expected = expected || '\\'
        when ch == '(' then expected = expected || '\('
        when ch == ')' then expected = expected || '\)'
        otherwise expected = expected || ch
      end
    end
    canvas = .PdfPageCanvas~new
    canvas~text(20, 20, 9, value)
    required = 'BT /F1 9 Tf 1 0 0 1 20 20 Tm (' || expected || ') Tj ET' || '0a'x
    if canvas~bytes \== required then raise syntax 88.900 array('PDF_ESCAPING_MISMATCH row ' || i)
    count = count + 1
  end
  return count
::method report
  use strict arg value
  return 'PDF-ESCAPE-CHECK count=' || value
::requires 'PdfCore.cls'
