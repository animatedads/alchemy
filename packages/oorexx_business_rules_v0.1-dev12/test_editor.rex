/* Architecture Tom Dyer. Implementation ChatGPT. */
n=0;b=.RuleBindings~new
call check b~declare('age','CUSTOMER','age','NUMBER'),'declare'
p=.NumericDecisionPlugin~new
s=.RuleEditorSession~new(p,b,'WHEN age GE 18 THEN YES ELSE NO')
d=s~inspect
call check d['STATUS']=='VALID' & d['GRAPH']\==.nil,'valid graph'
call check s~definition['LANGUAGE']=='NUMERIC-DECISION','export language'
call check s~edit(0,1,4,'IF')=='OK','edit'
call check s~revision==1,'revision increments'
call check s~inspect['STATUS']=='INVALID','invalid draft retained'
call check s~definition==.nil,'invalid not exported'
call check s~edit(0,1,2,'WHEN')=='STALE','stale edit'
call check s~edit(1,1,2,'WHEN')=='OK','repair'
call check s~inspect['STATUS']=='VALID','revalidated'
call check s~edit(2,1,4,'WHEN')=='UNCHANGED','no-op'
call check s~edit(2,0,1,'')=='INVALID_EDIT','invalid range'
call check s~edit(2,1,999,'')=='INVALID_EDIT','range overflow'
call check s~edit(2,1,0,'x'~copies(8193))=='SOURCE_LIMIT','source limit'
t=.RuleEditorSession~new(p,b,'WHEN age G')
c=t~completion(t~source~length+1)
call check c\==.nil,'completion'
idx=0
do i=1 to c['CANDIDATES']~items
  if c['CANDIDATES'][i]['INSERT']=='GE' then idx=i
end
call check idx>0,'operator candidate'
call check t~acceptCompletion(0,c['CURSOR'],idx)=='OK','apply candidate'
call check t~source=='WHEN age GE','replace token'
call check t~acceptCompletion(0,c['CURSOR'],idx)=='STALE','stale completion'
call check t~completion(0)==.nil,'invalid caret'
call check t~acceptCompletion(1,1,999)=='INVALID_CANDIDATE','invalid index'
f=.RuleEditorSession~new(.FeelExpressionPlugin~new,b,'if true then 1 else 2')
call check f~inspect['STATUS']=='VALID','feel validation'
call check f~inspect['GRAPH']\==.nil,'feel graph'
call check f~definition['VERSION']=='1.5-profile2','feel version'
g=.RuleEditorSession~new(p,b,'WHEN age GE ')
c=g~completion(g~source~length+1)
idx=0
do i=1 to c['CANDIDATES']~items
  if c['CANDIDATES'][i]['KIND']=='PLACEHOLDER' then idx=i
end
call check idx>0,'placeholder exposed'
call check g~acceptCompletion(0,g~source~length+1,idx)=='PLACEHOLDER','placeholder not inserted'
say 'PASS all' n 'editor checks'
exit 0
check:
  use strict arg ok,label
  if \ok then do
    say 'FAIL' label;exit 1
  end
  n+=1;say 'PASS' label;return
::requires 'rule_editor_session.cls'
::requires 'feel_expression.cls'
