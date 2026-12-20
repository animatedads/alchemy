/* Exercise recovery using a caller-provided disposable journal. */
parse arg journal
if journal == '' then exit 2
m = .BrandDrafts~new(journal)
if m~save('rf','Rasen Falcon',0) \== 'SAVED' then exit 1
m = .BrandDrafts~new(journal)
r = m~get('rf')
if r['name'] \== 'Rasen Falcon' | r['revision'] \= 1 then exit 1
if m~save('rf','Stale',0) \== 'CONFLICT' then exit 1
if m~save('rf','Updated',1) \== 'SAVED' then exit 1
m = .BrandDrafts~new(journal)
r = m~get('rf')
if r['name'] \== 'Updated' | r['revision'] \= 2 then exit 1
say 'PASS journal restart and revision recovery'
exit 0
::requires 'brandmodel.cls'
