/* BostonReaderService.cls - Boston Crab as a resident service on the grid  */
/* (v0.56). Architecture: Tom Dyer. Code: Claude (Opus 5.5).                */
/*                                                                          */
/* The service contract of rexxos_grid_emulator v0.1-dev9 (the grid chat):  */
/* init; state get and set (all of the state as one string); effects       */
/* (request): "EXTERNAL" or "NONE"; handle(request, world): the reply. The  */
/* estate keeps it live in one site with a backup in another, journals     */
/* each request, and moves the name SVC.<id> on takeover. This class has no */
/* checkpoint, replication, retry or failover code.                         */
/*                                                                          */
/* Requests, one a line (a line starting "#" is a comment to the grid):   */
/*   read name generation=G store=NODE role=objectId@sha256:hex ...         */
/*       a row of grid/BostonReadJob.cls's data, "##BOSTON-STORY##" made    */
/*       "read": read the story whose pins these are, through the Storage   */
/*       Fabric, as one step of grid/BostonReadJob.cls does; reply          */
/*       "name=<id>"                                                        */
/*   id NAME     the id this service gave NAME, or "unknown NAME"           */
/*   count       how many stories it has read                               */
/* The state is the readings given, "name=<first 16 hex>", sorted. Reading  */
/* touches nothing outside: every request is NONE, so a request the grid    */
/* lost mid-way is simply asked again.                                      */
::class BostonReaderService public
::method module_version class
  return "0.56"
::method module_lastChanged class
  return "2026-12-10"
::method module_version
  return "0.56"
::method module_lastChanged
  return "2026-12-10"
::method init
  expose given
  given = .Directory~new
::attribute state get
  expose given
  s = given~items
  do k over given~allIndexes~sort
    s = s k'='given[k]
  end
  return s
::attribute state set
  expose given
  use strict arg s
  given = .Directory~new
  parse var s . rest
  do w over rest~subWords
    parse var w k '=' v
    if k \== '' then given[k] = v
  end
::method effects
  use strict arg request
  return 'NONE'
::method handle
  expose given
  use strict arg request, world
  select
    when request~word(1) == 'read' then do
      got = .BostonReadJob~new('##BOSTON-STORY##' request~subWord(2), 1)~compute(1)
      parse var got nm '=sha256:' hex
      given[nm] = hex~left(16)
      return got
    end
    when request~word(1) == 'id' then do
      nm = request~word(2)
      if \given~hasIndex(nm) then return 'unknown' nm
      return nm'='given[nm]
    end
    when request~word(1) == 'count' then return 'count' given~items
    otherwise return 'unknown request' request~word(1)
  end
::requires 'BostonReadJob.cls'
