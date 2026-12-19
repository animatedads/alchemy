/* Bright warm lunar-core ROI centroid, ooRexx-owned and bounded.
 * Media JPEG/PNG RGB/RGBA frame interface requires width/height/pixelAt.
 * Designed for blue daylight sky with white/yellow Moon. The ROI must be
 * evidence-selected; a white lamp/sign can pass if the ROI is wrong.
 * This is a *photometric core*, not a calibrated lunar limb centroid.
 */
::options digits 30
::class MoonsaultMoonDiskCentroid public
::method measure class
  use strict arg frame,rx,ry,rw,rh
  numeric digits 20
  if \datatype(rx,'W') | \datatype(ry,'W') | -
     \datatype(rw,'W') | \datatype(rh,'W') then -
    raise syntax 88.900 array('integer Moon ROI')
  if rx<0 | ry<0 | rw<3 | rh<3 | rx+rw>frame~width | -
     ry+rh>frame~height | rw*rh>160000 then -
    raise syntax 88.900 array('Moon ROI bounded within image')
  weights=0;weightedX=0;weightedY=0;n=0
  minX=frame~width;maxX=0;minY=frame~height;maxY=0
  do yy=ry to ry+rh-1
    do xx=rx to rx+rw-1
      pixel=frame~pixelAt(xx,yy)
      r=pixel[1];g=pixel[2];b=pixel[3]
      /* Bright warmer-than-blue-sky core, deliberately non-general. */
      if r>=224 & g>=218 & r-b>=14 & g-b>=10 then do
        w=min(r-b,g-b)
        weights=weights+w;weightedX=weightedX+w*xx
        weightedY=weightedY+w*yy;n=n+1
        minX=min(minX,xx);maxX=max(maxX,xx)
        minY=min(minY,yy);maxY=max(maxY,yy)
      end
    end
  end
  out=.directory~new
  out['MATCHED_PIXELS']=n
  out['WEIGHTED_SUM']=weights
  if n<6 | weights<=0 then do
    out['STATUS']='INSUFFICIENT_WARM_DISK_EVIDENCE'
    return out
  end
  out['CENTROID_X']=weightedX/weights
  out['CENTROID_Y']=weightedY/weights
  out['BOUNDS']=.array~of(minX,minY,maxX,maxY)
  out['STATUS']='PROVISIONAL_LUNAR_CORE_IN_SELECTED_ROI'
  out['ASTROMETRIC_CENTROID_CALIBRATED']=.false
  return out
