numeric digits 18
n=0
a=.array~of(.array~of('AA.01','AA',0,109900),.array~of('B.01','B',109900,110000),.array~of('D.01','D',110000,120000))
b=.array~of(.array~of('B.02','B',100000,110000),.array~of('D.02','D',110000,220000))
s=.SpearRollingSeam~choose(a,1,b,100000,120000)
call check s[1]=3 & s[2]=2 & s[3]=110000 & s[4]=110000 & s[5]=0,'exact same canonical context across seam'
b[1][4]=110005; b[2][3]=110005
s=.SpearRollingSeam~choose(a,1,b,100000,120000)
call check s[3]=110000 & s[4]=110005 & s[5]=1,'nearby matching boundary'
b[1][4]=110100; b[2][3]=110100
s=.SpearRollingSeam~choose(a,1,b,100000,120000)
call check s[5]=4 & abs(s[3]-s[4])=100,'bounded seam fallback'
/* Compact and nested observations have identical numerical results. */
pcm=copies(copies('1027'x,2)||copies('F0D8'x,2),800)
labels=.array~of(.array~of('AA',0,200))
c=SpearRollingObserve(pcm,labels); d=SpearTemporalObserve(pcm,labels)
p=SpearTemporalFit(c,1); q=SpearTemporalFit(d,1)
ok=p[1][5]=q[1][5]
do phase=1 to 4
  do item=2 to 3
    do i=1 to 28
      x=p[1][6][phase][item][i]; y=q[1][6][phase][item][i]
      if abs(x-y)>0.000001*max(1,abs(y)) then ok=.false
    end
  end
end
call check ok,'compact moments numerical fit parity (1e-6 relative)'
say n 'rolling checks passed'
exit 0
check:
 use arg ok,label
 if \ok then do; say 'FAIL' label; exit 1; end
 say 'PASS' label; n+=1
 return
::requires 'lib/rolling.cls'
