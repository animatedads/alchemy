/* Architecture: Tom Dyer. Implementation: ChatGPT.
 * Estate JOB interface. Each line is an independent complete feature track.
 * id width height vertical-fov followed by exactly three sets of
 * x y z yaw pitch roll u v weight (metres/degrees/pixels).
 * Input coordinates and camera calibrations are explicit evidence, not inferred.
 * The estate owns placement, authorization, replay and residency. */
::class SurveyTrackJob public
::method init
  expose records rows
  use strict arg data,rows
  if \datatype(rows,'W') then raise syntax 88.900 array('positive integral rows',rows)
  if rows<1 then raise syntax 88.900 array('positive rows',rows)
  records=.array~new
  do line over data~makeArray('0a'x)
    line=line~strip
    if line=='' then iterate
    if words(line)<>31 then raise syntax 88.900 array('31 fields per complete track',words(line))
    records~append(line)
  end
::method steps
  expose records rows
  return (records~items+rows-1)%rows
::method zero
  return '-'
::method add
  use strict arg left,right
  if left=='-' then return right
  if right=='-' then return left
  entries=(left';'right)~makeArray(';')
  entries~sort
  seen=.directory~new
  output=''
  do entry over entries
    parse var entry key ',' .
    if seen~hasIndex(key) then raise syntax 88.900 array('duplicate feature in merged estate result',key)
    seen[key]=.true
    if output=='' then output=entry
    else output=output';'entry
  end
  return output
::method compute
  expose records rows
  use strict arg k
  numeric digits 50
  if \datatype(k,'W') then raise syntax 88.900 array('integer step',k)
  if k<1 then raise syntax 88.900 array('positive step',k)
  if k>self~steps then raise syntax 88.900 array('step within partition',k)
  output=self~zero
  do i=(k-1)*rows+1 to min(k*rows,records~items)
    row=records[i]
    parse var row key width height fovy fields
    if key=='' then raise syntax 88.900 array('feature identity','empty')
    if verify(key,'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789_-')<>0 then -
      raise syntax 88.900 array('portable feature identity',key)
    if \datatype(width,'W') then raise syntax 88.900 array('integer width',width)
    if \datatype(height,'W') then raise syntax 88.900 array('integer height',height)
    if width<1 then raise syntax 88.900 array('positive width',width)
    if height<1 then raise syntax 88.900 array('positive height',height)
    if \datatype(fovy,'N') then raise syntax 88.900 array('numeric vertical FOV',fovy)
    if fovy<=0 then raise syntax 88.900 array('positive vertical FOV',fovy)
    if fovy>=180 then raise syntax 88.900 array('vertical FOV less than 180',fovy)
    obs=.array~new
    do view=1 to 3
      parse var fields x y z yaw pitch roll u v w fields
      do value over .array~of(x,y,z,yaw,pitch,roll,u,v,w)
        if \datatype(value,'N') then raise syntax 88.900 array('numeric view field',value)
      end
      if u<0 then raise syntax 88.900 array('pixel in image',u)
      if u>=width then raise syntax 88.900 array('pixel in image',u)
      if v<0 then raise syntax 88.900 array('pixel in image',v)
      if v>=height then raise syntax 88.900 array('pixel in image',v)
      camera=.SurveyCamera~new('view-'view,.nil,1.60,fovy,width,height)
      camera~moveTo(x,y,z)
      camera~setAngles(yaw,pitch,roll)
      obs~append(.SurveyCameraImagePointObservation~new(key'-'view,key,camera,u,v,w,'ESTATE_INPUT'))
    end
    solved=.SurveyFeatureTriangulationSolver~solve(key,obs)
    if solved~accepted then do
      p=solved~point
      entry=key',SOLVED_POINT,'format(p~x,,6)','format(p~y,,6)','format(p~z,,6)','format(solved~rmsPerpendicularMetres,,6)
    end
    else entry=key','solved~status
    output=self~add(output,entry)
  end
  return output
::method report
  use strict arg state
  if state=='-' then return 'tracks=0'
  return 'tracks='state~makeArray(';')~items 'points='state
::requires 'SurveyFeatureTriangulation.cls'
