/* Architecture: Tom Dyer | Coding: ChatGPT (GPT-6.2).
   Measure source head in frame coordinates, using pinned Face Landmarker
   through Josep Maria Blasco's python.cls. No motion generation. */
numeric digits 16
parse arg source model output
mp=.py~import("mediapipe");np=.py~import("numpy");sp=.py~import("subprocess")
vis=.py~import("mediapipe.tasks.python.vision");tasks=.py~import("mediapipe.tasks.python")
base=tasks~BaseOptions~new(.py~kw("model_asset_path",model))
fm=vis~FaceLandmarker~create_from_options(vis~FaceLandmarkerOptions~new(.py~kw("base_options",base,"running_mode",vis~RunningMode~getattr("VIDEO"),"num_faces",1)))
w=640;h=360;buffer=np~empty(.array~of(h,w,3),.py~kw("dtype","uint8"))
decoder=sp~Popen~new(.array~of("ffmpeg","-nostdin","-v","error","-threads",.py~str("2"),"-i",source,"-an","-sn","-vf","scale=640:360,format=rgb24","-f","rawvideo","pipe:1"),.py~kw("stdout",sp~PIPE))
s=.stream~new(output);s~open("write replace");i=0;n=0
do while decoder~stdout~readinto(buffer)~string=w*h*3
  image=mp~Image~new(.py~kw("image_format",mp~ImageFormat~getattr("SRGB"),"data",buffer))
  f=fm~detect_for_video(image,i*40);r=.directory~new;r["frame"]=i;r["face"]=.nil
  if .py~len(f~face_landmarks)~string>0 then do
    p=f~face_landmarks[0];loX=1;loY=1;hiX=0;hiY=0
    do j over .array~of(10,338,297,332,284,251,389,356,454,323,361,288,397,365,379,378,400,377,152,148,176,149,150,136,172,58,132,93,234,127,162,21,54,103,67,109)
      v=p[j];x=v~x~string;y=v~y~string;loX=min(loX,x);hiX=max(hiX,x);loY=min(loY,y);hiY=max(hiY,y)
    end
    q=.directory~new;q["oval"]=.array~of(loX,loY,hiX,hiY);q["nose"]=xy(p[1]);q["forehead"]=xy(p[10]);q["chin"]=xy(p[152]);q["eyeL"]=xy(p[473]);q["eyeR"]=xy(p[468]);r["face"]=q;n+=1
  end
  if s~lineout(.json~toJSON(r))<>0 then exit 2
  i+=1
end
if decoder~wait~string<>0 then exit 3
s~close;ignore=fm~close
say "Measured" n "face frames /" i
exit 0
xy: procedure
 use strict arg v
 return .array~of(v~x~string,v~y~string)
::requires "python.cls"
::requires "json.cls"
