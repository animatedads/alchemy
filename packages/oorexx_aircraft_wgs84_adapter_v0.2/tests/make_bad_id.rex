/* Construct a binary adversarial TSV fixture with genuine ooRexx; never modify
   original ADS-B archives. Arg 1: output path, 2: receivers|flights,
   3: hex octet. Files are disposable and may include raw NUL/ESC controls. */
parse arg path mode hex
if path='' | (mode\=='receivers' & mode\=='flights') | \datatype(hex,'X') | length(hex)\==2 then exit 2
sep='09'x
s=.stream~new(path)
if s~open('write replace')\=='READY:' then exit 2
if mode=='receivers' then do
  s~lineout('cell_id'||sep||'lat_deg'||sep||'lon_deg'||sep||'h_ellipsoid_m')
  s~lineout('CELL'||x2c(hex)||'X'||sep||'0'||sep||'0'||sep||'0')
end
else do
  s~lineout('flight_id'||sep||'emission_utc_s'||sep||'lat_deg'||sep||'lon_deg'||sep||'h_ellipsoid_m')
  s~lineout('FLT'||x2c(hex)||'X'||sep||'1000'||sep||'0'||sep||'0.01'||sep||'1000')
  s~lineout('FLT'||x2c(hex)||'X'||sep||'1010'||sep||'0'||sep||'0.02'||sep||'1000')
end
s~close
exit 0
