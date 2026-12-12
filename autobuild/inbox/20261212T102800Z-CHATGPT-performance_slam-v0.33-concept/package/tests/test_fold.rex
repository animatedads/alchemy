parse arg input
f=.stream~new(input)
if f~open('READ')\=='READY:' then exit 2
data=f~charin(,f~chars);f~close
app=.EmphasisFold~new(data,1);total=app~zero
do k=1 to app~steps
  total=app~add(total,app~compute(k))
end
if app~report(total)\=='cues=20 gainCent=900' then raise syntax 88.900 array('Unexpected aggregate')
say 'PASS' app~report(total)
exit 0
::requires 'EmphasisFold.cls'
