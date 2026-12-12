/* Direct witness: exact bytes plus simulated serialization, not grid failover. */
parse arg path
f=.stream~new(path)
if f~open('READ')\=='READY:' then exit 2
probe=.DnsGridProbe~new
n=0
do while f~lines>0
  request=f~linein
  if request=='' then iterate
  n+=1
  answer=probe~handle(request,.nil)
  if n=4 | n=8 then do
    replacement=.DnsGridProbe~new
    replacement~state=probe~state
    if replacement~handle(request,.nil)\==answer then exit 3
    probe=replacement
  end
end
f~close
if n<>12 | probe~state\=='2' then exit 4
say 'PASS 12 DNS grid fixture requests; state restore after requests 4 and 8'
exit 0
::requires 'DnsGridProbe.cls'
