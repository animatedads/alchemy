parse arg cls data
f=.stream~new(cls);src=f~arrayIn;f~close
p=.Package~new('EmphasisFold',src)
f=.stream~new(data);bytes=f~charin(,f~chars);f~close
app=p~findClass('EmphasisFold')~new(bytes,1);total=app~zero
do k=1 to app~steps
  total=app~add(total,app~compute(k))
end
if app~report(total)\=='cues=20 gainCent=900' then raise syntax 88.900 array('Dynamic fold mismatch')
say 'PASS dynamic package' app~report(total)
