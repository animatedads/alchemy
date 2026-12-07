/* Output path is supplied only by the trusted local caller. */
use strict arg outputPath
payload = .PoiDemoWorkbench~new~snapshot
jsonText = .JSON~new~toJSON(payload)
out = .stream~new(outputPath)
if out~open('write replace') \== 'READY:' then exit 2
out~charOut(jsonText)
out~close
say 'Wrote synthetic POI presentation:' outputPath
exit 0
::requires 'PoiDemoWorkbench.cls'
::requires 'json.cls'
