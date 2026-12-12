numeric digits 18
good=0
f=.array~new; muA=.array~new; muB=.array~new; var=.array~new
do i=1 to 13
  muA~append(0); muB~append(30); var~append(1)
end
do i=1 to 8; f~append(muA); end
do i=1 to 8; f~append(muB); end
p=.array~of(.array~of('AA',muA,var,8,4),.array~of('B',muB,var,8,4))
s=SpearPhoneStream(f,p)
call check s~items=2 & s[1][1]=='AA' & s[1][2]=0 & s[1][3]=8 & s[2][1]=='B' & s[2][2]=8 & s[2][3]=16,'acoustic path exact, no words passed'
lex=.array~of(.array~of('ab',.array~of('AA','B'),20),.array~of('ba',.array~of('B','AA'),1))
call check SpearPhoneWords(.array~of('AA','B'),lex)=='ab','exact pronunciation mapping'
call check SpearPhoneWords(.array~of('AA','B','SIL','B','AA'),lex)=='ab ba','separate word mapping'
call check SpearPhoneWords(.array~of('SIL'),lex)=='','silence makes no words'
all=.array~new
do n=0 to 4
  do v=0 to 2**n-1
    a=.array~new
    do k=0 to n-1
      if v%(2**k)//2=0 then a~append('AA')
      else a~append('B')
    end
    all~append(a)
  end
end
pairs=0
do a over all
  do b over all
    expected=SpearWordErrors(a,b); got=SpearPhoneErrors(a,b)
    if expected~toString('L',' ')\==got~toString('L',' ') then do; say 'FAIL PER parity'; exit 1; end
    pairs+=1
  end
end
call check pairs=961,'961 exact PER parity comparisons'
say good 'phonetic checks passed'
exit 0
check:
  use arg ok,label
  if \ok then do; say 'FAIL' label; exit 1; end
  say 'PASS' label
  good+=1
  return
::requires 'spearphonetic' LIBRARY
::requires 'spearlexical' LIBRARY
