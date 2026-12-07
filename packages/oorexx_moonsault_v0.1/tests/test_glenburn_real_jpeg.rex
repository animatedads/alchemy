/* Optional REAL image qualification: explicit path, no private image output.
 * Requires Media Object Access native JPEG codec / librexx on test host.
 * The shared 1152x1536 JPEG is a reencoded copy with no EXIF/GPS.
 * The ROI is manually preselected; not a blind full-image Moon detector.
 */
parse arg jpeg
if jpeg='' then do
  say 'SKIP require path to user-authorised, private Glenburn JPEG'
  exit 0
end
source=.MediaLocalByteSource~new(jpeg)
frame=.MediaJpegFile~new(source)~decode
if frame~width<>1152 | frame~height<>1536 then do
  say 'FAIL wrong image geometry'
  exit 2
end
r=.MoonsaultMoonDiskCentroid~measure(frame,520,460,45,45)
source~close
if r['STATUS']\='PROVISIONAL_LUNAR_CORE_IN_SELECTED_ROI' then do
  say 'FAIL Moon not detected in selected ROI'
  exit 2
end
if abs(r['CENTROID_X']-541.8)>1.0 | abs(r['CENTROID_Y']-480.1)>1.0 then do
  say 'FAIL lunar bright core moved beyond expected image coordinates'
  exit 2
end
if r['MATCHED_PIXELS']<25 | r['MATCHED_PIXELS']>100 then do
  say 'FAIL unexpected lunar core dimensions'
  exit 2
end
say 'GLENBURN JPEG PROVISIONAL BRIGHT-DISK ROI PASS'
say 'Moon pixel centre' r['CENTROID_X'] r['CENTROID_Y']
say 'NO GPS/EXIF recovered, no independent camera-pose qualification'
::requires 'MoonsaultMoonDiskCentroid.cls'
::requires 'MediaJpegFile.cls'
::requires 'MediaLocalByteSource.cls'