/* Run inside the existing NotNotes dev15 independent MI fixture. */
use strict arg name,proxy,work
rounds=500
if name=="MI-US" then rounds=75
reader=.InitechEstateRead~new(proxy,name,name||":initech",rounds)
answer=reader~read("PR-1001")
select
  when name=="MI-ALICE" then do
    if \answer["ok"] then return 21
    if answer["value"]["KEY"]\=="PR-1001" then return 22
    page=reader~list(0,2)
    if \page["ok"] then return 23
    if page["value"]["ROWS"]~items\==2 then return 24
    say "INITECH_ESTATE_ALICE_READ_PAGE_PASS"
  end
  when name=="MI-BOB" then do
    if answer["ok"] | answer~hasIndex("value") then return 25
    if answer["code"]=="" | wordpos(answer["code"],"NO_REPLY UNAVAILABLE INVALID_REPLY INVALID_ARGUMENT")>0 then return 25
    say "INITECH_ESTATE_BOB_DENIED_PASS"
  end
  when name=="MI-US" then do
    if answer["ok"] | answer~hasIndex("value") then return 26
    if wordpos(answer["code"],"NO_REPLY UNAVAILABLE")==0 then return 27
    say "INITECH_ESTATE_US_DENIED_PASS"
  end
  otherwise return 28
end
/* Keep the original provider-owned process client gates, including role and
 * zone tests. Only the disposable fixture's client entrypoint is extended. */
original=.Routine~newFile(value("NOTNOTES_DEMO_ROOT",,"ENVIRONMENT")||"/tests/process/mi_client_original.rex")
return original~call(name,proxy,work)
::requires "GridEmulator.cls"
::requires "InitechEstateRead.cls"

::requires "InitechEstateRead.cls"
