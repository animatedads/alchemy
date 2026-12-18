/* Native SVG terrain composition smoke with a deliberately tiny model.
 * Checks output semantics without claiming photographic camera qualification.
 */
parse arg out
if out=='' then out='test_native_svg_composition.svg'
r=.HarbourNativeSkyline~new(.FakePanorama~new,.FakeClassifiedTile~new,400)
if r~patchCount<1 | r~landPatches<1 | r~waterPatches<1 then do
  say 'FAIL terrain role mixture'
  exit 3
end
receipt=r~renderSite('TEST',out,640,320)
if receipt[1]<>r~patchCount then do
  say 'FAIL patch counter mismatch'
  exit 3
end
check=0;terrain=0;polygon=0;endSvg=0;inTerrain=.false;terrainPolygons=0
 do while lines(out)>0
  line=linein(out)
  if pos('ELVIS_AHD71_CLASSIFIED_TERRAIN',line)>0 then do;terrain+=1;inTerrain=.true;end
  if inTerrain & line~left(8)=='<polygon' then terrainPolygons+=1
  if inTerrain & line=='</g>' then inTerrain=.false
  if line~left(8)=='<polygon' then polygon+=1
  if pos('</svg>',line)>0 then endSvg+=1
  check+=1
end
call stream out,'C','CLOSE'
if terrain\=1 | polygon<1 | terrainPolygons<1 | endSvg\=1 | inTerrain then do
 say 'FAIL native SVG composition' terrain polygon endSvg
 exit 3
end
say 'PASS native SVG composition' polygon 'terrain polygons in' check 'lines'
exit 0
::class FakeClassifiedTile public
::method sample
 use strict arg x,y
 d=.directory~new
 if y>1200 then do;d['STATUS']='UNKNOWN_UNCLASSIFIED_ROLE';return d;end
 if x<0 then do;d['STATUS']='WATER_NOT_LAND';return d;end
 d['STATUS']='LAND_AHD';d['HEIGHT_M']=22
 return d
::class FakePanorama public
::method siteCamera
 use strict arg site
 return .array~of(0,1000,75)
::method project
 use strict arg pt,cam,w,h,top=55,bottom=(0-35)
 return .array~of(0.5*w+pt[1]*0.05,0.5*h-pt[3]*0.1,100,180,0)
::method render
 use strict arg site,dest,w,h
 call lineout dest,'<svg xmlns="http://www.w3.org/2000/svg" width="'w'" height="'h'">'
 call lineout dest,'<rect x="0" y="0" width="'w'" height="'h'" fill="#fff"/>'
 call lineout dest,'<polygon points="0,0 1,0 0,1" fill="#f00"/>'
 call lineout dest,'</svg>'
 call stream dest,'C','CLOSE'
 return .array~of(0,1000,75)
::requires 'HarbourNativeSkyline.cls'
