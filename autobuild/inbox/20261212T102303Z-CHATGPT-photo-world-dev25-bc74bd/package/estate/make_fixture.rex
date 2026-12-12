/* Synthetic fixture only; no real images or private evidence. */
numeric digits 50
parse arg path
if path=='' then raise syntax 88.900 array('fixture output path','empty')
ctx=.MathContext~decimal(30)
bundle=.SurveyBundle~new(.SurveyWorld~new(ctx))
do i=1 to 8
  target=.MathVector3~new(6,i/10-0.4,1.2,ctx)
  row='track-'i 1536 1152 60
  do view=1 to 3
    y=view-2
    cam=.SurveyCamera~new('view-'view,.nil,1.6,60,1536,1152)
    cam~moveTo(0,y,1.6)
    cam~setAngles(0,0,0)
    pixel=bundle~project(cam,target)
    if pixel==.nil then raise syntax 93.900 array('fixture point projects',i)
    row=row 0 y 1.6 0 0 0 pixel 1
  end
  call lineout path,row
end
call lineout path
return 0
::requires 'SurveyBundle.cls'
