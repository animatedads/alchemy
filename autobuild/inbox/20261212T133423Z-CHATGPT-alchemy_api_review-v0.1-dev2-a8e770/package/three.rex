/* Read framed manifests; require an explicit terminator and matching size. */
svc=.ThreeWay~new
ended=0
do while lines()>0
  parse pull line
  answer=svc~handle(line,.nil)
  select
    when word(answer,1)=='OPEN' then iterate
    when wordpos(word(answer,1),'COMPLETE REVIEW')>0 then do
      ended=1
      say answer
    end
    when wordpos(answer,'UNCHANGED SHARED LEFT RIGHT CONFLICT')>0 then do
      parse var line . . . . path
      if answer\=='UNCHANGED' then say answer path
    end
    otherwise
      say answer
      exit 2
  end
end
if \ended then do
  say 'MISSING END'
  exit 2
end
if word(answer,1)=='REVIEW' then exit 1
exit 0
::requires 'ThreeWay.cls'
