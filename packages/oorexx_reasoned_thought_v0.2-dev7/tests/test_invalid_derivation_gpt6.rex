/* Invalid-graph certificate regression. Architecture: Tom Dyer.
 * Coding: ChatGPT. REQ-00002661. Synthetic structural inputs only. */
signal on syntax name failedSyntax
checks=0
c=.EvidenceCombiner~new
a=.AuditProp~new
a~add(.AuditGround~new("bad","SIDEWAYS",2,"bad-source"))
a~add(.AuditGround~new("ok","SUPPORT",2,"source-one"))
b=.AuditProp~new
b~add(.AuditGround~new("bad","SIDEWAYS",2,"bad-source"))
b~add(.AuditGround~new("ok","REBUT",4,"source-two","GENERAL","", "other note"))
da=c~evaluate(a); db=c~evaluate(b)
call check da["status"]="INVALID" & db["status"]="INVALID", "both graphs rejected"
call check \da["assertible"] & \da["settled"] & \db["assertible"] & \db["settled"], "fail closed"
call check da["derivation"] \== db["derivation"], "different rejected inputs are distinguishable"
call check da["derivationVersion"]=="ordinal-evidence-combiner/0.4-invalid", "explicit invalid transcript version"
call check da["validationNotes"]~items>0, "diagnostics retained"
rev=.AuditProp~new
rev~add(a~grounds[2]); rev~add(a~grounds[1])
dr=c~evaluate(rev)
call check dr["derivation"]==da["derivation"], "distinct input order invariant"
dup1=.AuditProp~new
dup1~add(.AuditGround~new("dup","SUPPORT",2,"origin-one"))
dup1~add(.AuditGround~new("dup","REBUT",3,"origin-two"))
dup2=.AuditProp~new
dup2~add(dup1~grounds[2]); dup2~add(dup1~grounds[1])
dd1=c~evaluate(dup1); dd2=c~evaluate(dup2)
call check dd1["status"]="INVALID" & dd2["status"]="INVALID", "duplicate IDs reject"
call check dd1["derivation"]==dd2["derivation"], "duplicate order invariant"
dup2~add(dup1~grounds[1])
dd3=c~evaluate(dup2)
call check dd3["derivation"] \== dd1["derivation"], "duplicate multiplicity preserved"
empty1=.AuditProp~new
empty1~add(.AuditGround~new("","SUPPORT",2,"origin-one"))
empty2=.AuditProp~new
empty2~add(.AuditGround~new("","SUPPORT",2,"origin-two"))
de1=c~evaluate(empty1); de2=c~evaluate(empty2)
call check de1["status"]="INVALID" & de2["status"]="INVALID", "empty IDs reject"
call check de1["derivation"] \== de2["derivation"], "empty ID evidence remains bound"
floor=.AuditProp~new(3)
floor~add(a~grounds[1]); floor~add(a~grounds[2])
df=c~evaluate(floor)
call check df["derivation"] \== da["derivation"], "assertion policy bound"
scope1=.AuditProp~new(2,.false)
scope1~add(.AuditGround~new("bad","SIDEWAYS",2,"source","SPECIFIC"))
scope2=.AuditProp~new(2,.true)
scope2~add(scope1~grounds[1])
ds1=c~evaluate(scope1); ds2=c~evaluate(scope2)
call check ds1["derivation"] \== ds2["derivation"], "observed binding policy bound"
n1=.AuditProp~new
n1~add(.AuditGround~new("bad","SIDEWAYS",2,"source","GENERAL","","a:b"))
n2=.AuditProp~new
n2~add(.AuditGround~new("bad","SIDEWAYS",2,"source","GENERAL","","a|b"))
dn1=c~evaluate(n1); dn2=c~evaluate(n2)
call check dn1["derivation"] \== dn2["derivation"], "note bytes bound"
good=.AuditProp~new
good~add(.AuditGround~new("ok","SUPPORT",3,"document"))
dg=c~evaluate(good)
call check dg["status"]="SUPPORTED" & dg["assertible"], "valid input still supported"
call check dg["derivationVersion"]=="ordinal-evidence-combiner/0.3.1", "valid transcript format unchanged"
say "INVALID DERIVATION AUDIT PASS ("checks" checks)"
exit 0
check:
 use strict arg ok, description
 checks+=1
 if ok then do; say "PASS" description; return; end
 say "FAIL" description
 exit 1
failedSyntax:
 say "SYNTAX" rc sigl condition("D")
 exit 2
::class AuditProp
::method init
 expose list af specific
 use strict arg af=2, specific=.false
 list=.array~new
::method id
 return "P1"
::method statement
 return "Test proposition"
::method grounds
 expose list
 return list
::method add
 expose list
 use strict arg g
 list~append(g)
::method assertFloorRank
 expose af
 return af
::method settleFloorRank
 return 4
::method acceptsBinding
 expose specific
 use strict arg b
 return b=="GENERAL" | (b=="SPECIFIC" & specific)
::class AuditGround
::method init
 expose id kind tier sourceUtterance binds undercutsGroundId note
 use strict arg id,kind,tier,sourceUtterance,binds="GENERAL",undercutsGroundId="",note=""
::attribute id get
::attribute kind get
::attribute tier get
::attribute sourceUtterance get
::attribute binds get
::attribute undercutsGroundId get
::attribute note get
::method targetId
 return "P1"
::requires "EvidenceCombiner.cls"
