/* GridLabels.cls -- residency labels and the zones each is lawful in (rexxos_grid_emulator v0.1-dev20).
   Architecture: Tom Dyer (12 Dec 2026: "we found one no-eu but uk and us situation with was material coded fvey").
   Coding: Claude (Opus 5.5), grid chat.

   Up to dev19 the emulator knew two labels, ANY and UK-RESIDENT, written into each check.  A label now names a set
   of zones, and every check (hub, placement, MI, storage, relay hop, audit) asks this table:

     ANY            every zone
     UK-RESIDENT    UK
     FVEY           UK US CA AU NZ (the Five Eyes; not the EU)
     EU-RESIDENT    the EU member states (two-letter zones: AT BE ... SK), and EU

   A zone is the first two letters of a site, upper case (uk-london is UK, de-frankfurt DE, ie-dublin IE).  A
   scenario adds or changes a label with LABEL name zone zone ...; the runner also puts the table in GRID_LABELS
   ("NAME=Z Z;NAME=Z") so MI processes see the same table.  A label the table does not know is lawful nowhere. */
::class GridLabels public
::method module_version class
  return "0.1-dev20"
::method module_lastChanged class
  return "2026-12-12"
::method init class
  expose table
  table=.directory~new
  table["UK-RESIDENT"]="UK"
  table["FVEY"]="UK US CA AU NZ"
  table["EU-RESIDENT"]="EU AT BE BG CY CZ DE DK EE ES FI FR GR HR HU IE IT LT LU LV MT NL PL PT RO SE SI SK"
  env=value("GRID_LABELS",,"ENVIRONMENT")
  do d over env~makeArray(";")
    parse var d n "=" z
    if n~strip\=="" then table[n~strip~upper]=z~space~upper
  end
::method define class
  expose table
  use strict arg label, zones
  label=label~upper; zones=zones~space~upper
  if label=="ANY" then raise syntax 93.900 array("LABEL ANY is every zone; it cannot be redefined")
  if label=="" | zones=="" then raise syntax 93.900 array("LABEL name zone zone ...")
  table[label]=zones
  return label
::method known class
  expose table
  use strict arg label
  return label~upper=="ANY" | table~hasIndex(label~upper)
::method zones class             /* "*" for ANY, "" for a label not in the table */
  expose table
  use strict arg label
  label=label~upper
  if label=="ANY" then return "*"
  if \table~hasIndex(label) then return ""
  return table[label]
::method lawful class
  use strict arg label, zone
  z=self~zones(label)
  if z=="*" then return .true
  return wordpos(zone~upper, z)>0
::method envText class           /* the table for GRID_LABELS */
  expose table
  out=""; do n over table~allIndexes~sort; out=out";"n"="table[n]; end
  return out~substr(2)
/* the label for data derived from both: lawful only where both are.  .nil when no zone is left, or when no label in
   the table names exactly the zones left (the result could not be labelled, so it is not made) */
::method combine class
  expose table
  use strict arg a, b
  a=a~upper; b=b~upper
  if a==b then return a
  if a=="ANY" then return b
  if b=="ANY" then return a
  za=self~zones(a); zb=self~zones(b)
  both=""; do z over za~makeArray(" "); if wordpos(z, zb)>0 then both=both z; end
  both=both~strip
  if both=="" then return .nil
  do n over table~allIndexes~sort
    if table[n]~words==both~words then do
      same=1; do z over both~makeArray(" "); if wordpos(z, table[n])=0 then same=0; end
      if same then return n
    end
  end
  return .nil
