/* Native WER parity and lexical decoder on artificial input. */
numeric digits 18
s=.SpearScorer~new
seq=.array~of(.array~new)
do n=1 to 4
  do i=0 to 2**n-1
    a=.array~new
    do j=0 to n-1
      if (i%(2**j))//2=0 then a~append('a')
      else a~append('b')
    end
    seq~append(a)
  end
end
checks=0
do a over seq
  do b over seq
    r=s~distance(a~toString('L',' '),b~toString('L',' ')); v=SpearWordErrors(a,b)
    do i=1 to 5
      if r[i]\=v[i] then do; say 'FAIL native WER parity'; exit 1; end
    end
    checks+=1
  end
end
say 'PASS native WER parity' checks 'pairs'
/* Two unambiguous artificial one-phone words with duration model. */
m=.SpearAcousticModel~new
a=.array~new; b=.array~new
do i=1 to 13; a~append(0); b~append(10); end
do i=1 to 10; m~add('AA',.array~of(a)); m~add('BB',.array~of(b)); end
m~addDuration('AA',10); m~addDuration('BB',10)
lex=.directory~new; lex['a']=.array~of('AA'); lex['b']=.array~of('BB')
counts=.directory~new; counts['a']=1; counts['b']=1
dec=.SpearLexicalDecoder~new(m,lex,counts)
f=.array~new
do i=1 to 10; f~append(a); end
do i=1 to 10; f~append(b); end
out=dec~decode(f)
if out[1]\=='a b' then do; say 'FAIL synthetic lexical' out[1]; exit 1; end
say 'PASS native lexical decoding'
if .SpearCaption~normalize('South 54 1,900 1982.')\=='south fifty four nineteen hundred nineteen eighty two' then do
  say 'FAIL normalization'; exit 1
end
say 'PASS caption normalization'
say '3 checks; 0 failures'
::requires 'lib/lexical.cls'
::requires 'lib/caption.cls'
::requires 'spearlexical' LIBRARY
