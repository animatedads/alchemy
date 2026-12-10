/* Actual Server v0.17, synthetic published authority. */
bytes="Published exact text | no fallback"
ref=.table~new
ref["resourceId"]="WINDOWS.QUALIFICATION.TEXT"; ref["version"]="2"; ref["resourceClass"]="TEXT"; ref["locale"]="en-GB"
ref["contentAddress"]="sha512:52cc10698f2e3977a5f2584d1185555219846bdb4886cbf9f1c5b8b41105c43a3bd77e3e4edcf42ba05e2760bc911ace4ed8e117d45e6b54e0c575ddebd5499f"
binding=.table~new; binding["role"]="PRIMARY_CONTENT"; binding["required"]=.true; binding["resourceRef"]=ref
meta=.table~new; meta["resourceBindings"]=.array~of(binding)
d=.table~new; d["primitive"]="TEXT"; d["metadata"]=meta
authority=.WindowsPublishedTextFixture~new(ref,bytes)
resolver=.WireWindowsResourceText~new(authority)
r=resolver~resolve(d); call check r~ok & r~value==bytes,"exact published bytes"
r=.WireWindowsResourceText~new~resolve(d); call check \r~ok,"no authority"
authority~bytes="tampered"
r=resolver~resolve(d); call check \r~ok,"tampered publication"
authority~bytes=bytes; authority~mediaType="text/html"
r=resolver~resolve(d); call check \r~ok,"wrong media"
authority~mediaType="text/plain"; authority~wrongLocale=.true
r=resolver~resolve(d); call check \r~ok,"wrong locale"
authority~wrongLocale=.false
binding["url"]="https://invalid.example/"
r=resolver~resolve(d); call check \r~ok,"definition URL forbidden"
binding~remove("url")
d["resourceBindings"]=.array~of(binding)
r=resolver~resolve(d); call check \r~ok,"ambiguous binding locations"
d~remove("resourceBindings")
f=.WireWindowsEstateFixture~new(.false,authority); app=f~app; view=f~view; bridge=f~bridge
def=.WireUIElementDefinition~new("WINDOWS_PUBLISHED","1","TEXT","","inline label","",meta,"published-definition-address")
call check app~registerDefinition(def)~ok,"register resource definition"
sub=.WireUISubscription~new("WINDOWS.PUBLISHED","1","qualification")
call check sub~addDefinition(def~definitionKey),"add resource definition"
app~addSubscription(sub)
call check app~activateSubscription("WINDOWS.PUBLISHED")~ok,"authorise resource definition"
slots=.table~new; slots["text"]="unapproved inline copy"
call check view~createInstance("published",def~definitionKey,slots,"workspace")~ok,"server resource instance"
call check f~connect,"manifest and approved publication"
call check pos("WIRE_STATE|published|text|"bytes,bridge~stateEnvelope)>0,"verified text projected"
call check pos("unapproved inline copy",bridge~stateEnvelope)==0,"inline copy not projected"
r=view~setSlot("published","text","replacement inline copy")
call check r~ok & bridge~accept(r~value),"ordinary slot update"
call check pos("WIRE_STATE|published|text|"bytes,bridge~stateEnvelope)>0,"resource remains authoritative"
call check pos("replacement inline copy",bridge~stateEnvelope)==0,"no replacement copy"
call check app~deactivateSubscription("WINDOWS.PUBLISHED")~ok,"deauthorise resource"
call check app~refreshDefinitionManifest(.true)~ok,"manifest refresh"
do m over app~drainOutbound; call check \bridge~accept(m),"deauthorisation fails closed"; end
call check bridge~blocked & bridge~stateEnvelope=="WIRE_ESTATE","resource fenced"
say "PASS published text, wrong identity/media/hash, no inline fallback, deauthorisation"
exit 0
check:
  use strict arg ok,what
  if \ok then do; say "FAIL" what; exit 1; end
  return
::class WindowsPublishedTextFixture
::attribute bytes
::attribute mediaType
::attribute wrongLocale
::method init
  expose reference bytes mediaType wrongLocale
  use strict arg reference,bytes
  mediaType="text/plain"; wrongLocale=.false
::method resolve
  expose reference bytes mediaType wrongLocale
  use strict arg request
  actual=.table~new
  do k over reference~allIndexes
    actual[k]=reference[k]
  end
  if wrongLocale then actual["locale"]="en-US"
  answer=.table~new; answer["reference"]=actual; answer["bytes"]=bytes; answer["mediaType"]=mediaType
  return answer
::requires "WireWindowsEstateFixture.cls"
::requires "WireWindowsResourceText.cls"
