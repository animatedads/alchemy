/* Power SLAM v0.42: native ooRexx 360-degree Sydney Harbour skylines.
 * Scene geometry, bridge, roles, DEM and SVG geometry are all ooRexx.
 * No Python image/model/geometry code. SVG rasterisation is optional external.
 */
numeric digits 20
call RxFuncAdd 'MathLoadFuncs','rxmath','MathLoadFuncs'
call MathLoadFuncs
parse arg heightFile maskFile outdir sitesArg resolutionArg
if heightFile=='' | maskFile=='' | outdir=='' then do
  say 'USAGE rexx render_sydney_harbour_v042.rex HEIGHT.words WATER.words OUTPUT_DIR [SITE|ALL] [STEP_METRES]'
  exit 2
end
if sitesArg=='' then sitesArg='ALL'
if resolutionArg=='' then resolutionArg=100
roles=.HarbourClassifiedWords~new(maskFile)
if \roles~compatibleWith(heightFile) then do
  say 'ERROR: Water map and height grid have different MGA56 references'
  exit 2
end
heights=.HarbourWordsMGA~new(heightFile)
evidence=roles~evidence
terrain=.HarbourWordsSceneTile~new(heights,0.9,evidence)
model=.HarbourOcclusionPanorama~new
info=model~configure
archCount=.HarbourBridgeArch~apply(model~scene)
if archCount<>86 then do
  say 'ERROR: Bridge arch expected 86 native solids, got' archCount
  exit 2
end
renderer=.HarbourNativeSkyline~new(model,terrain,resolutionArg)
allSites=.array~of('KIRRIBILLI','CIRCULAR','BLUES','NORTH_PTZ','BLUES_PT','OPERA_WEST_WALK')
if sitesArg~upper<>'ALL' then allSites=.array~of(sitesArg~upper)
logfile=outdir||'/native_skyline_manifest.txt'
call SysFileDelete logfile
call lineout logfile,'Power SLAM native ooRexx v0.42'
call lineout logfile,'Renderer=ooRexx 5.3; DEM=AHD71 50m; role grid=independent W/L/X'
call lineout logfile,'Bridge arch solids='archCount
call lineout logfile,'Terrain patches='renderer~patchCount 'land='renderer~landPatches 'water='renderer~waterPatches
call lineout logfile,'Sea surface=0m AHD, structure height model=provisional, scale=1:1'
do site over allSites
  file=outdir||'/'||site~lower||'_native_360.svg'
  receipt=renderer~renderSite(site,file,2880,720)
  say 'NATIVE_SVG' site file 'bytes' stream(file,'C','QUERY SIZE')
  call lineout logfile,site'='file
end
call stream logfile,'C','CLOSE'
say 'PASS: native skyline render' allSites~items 'camera sites; arch' archCount 'solids; terrain patches' renderer~patchCount
exit 0
::requires 'SlamHarbourOcclusion.cls'
::requires 'SlamHarbourBridgeArch.cls'
::requires 'HarbourClassifiedWords.cls'
::requires 'HarbourNativeSkyline.cls'
