/* Prove the grid's exact .Package~new(app source lines) path works locally. */
signal on syntax name fail
parse arg file
s=.stream~new(file)
call check s~open('read')='READY:', 'loader file open'
lines=.array~new
do while s~lines>0; lines~append(s~linein); end
ignore=s~close
c=.Package~new('X25EstateJob',lines)~findClass('X25EstateJob')
call check c<>.nil, 'dynamic class found'
j=c~new('17|00FF2A|1|1' || '0a'x,1)
call check j~steps=1, 'dynamic class instantiated'
x=j~compute(1)
call check word(x,1)=1, 'dynamic compute'
say 'PASS dynamic .Package grid job loader and requires contract'
exit 0
check:
 use strict arg v,desc
 if \v then do; say 'FAIL' desc; exit 1; end
 return
fail:
 say 'FAIL loader rc' rc 'sigl' sigl
 d=condition('O'); say d['MESSAGE']
 exit 1