/* Public, candidate-only institutional vocabulary. Architecture Tom Dyer;
   implementation ChatGPT. Independently versioned; no access authority.
   Snapshot inherited from dev5 lexical vocabulary, not a statutory register. */
::class NelsonInstitutionalKnowledge public
::constant module_version '0.1-dev1'
::constant module_lastChanged '2026-12-12'
::method revision
  return 'nelson-institutions-20261212-r1'
::method records
  /* ID | country hint | long alias | exact-case alias | context-required alias.
     Country is an institutional affiliation, NEVER a handling permission. */
  rows=.array~new
  rows~append('AU.ASIO|AU|AUSTRALIAN SECURITY INTELLIGENCE ORGANISATION|ASIO|')
  rows~append('AU.ASIS|AU|AUSTRALIAN SECRET INTELLIGENCE SERVICE||ASIS')
  rows~append('AU.ASD|AU|AUSTRALIAN SIGNALS DIRECTORATE||ASD')
  rows~append('AU.AGO|AU|AUSTRALIAN GEOSPATIAL INTELLIGENCE ORGANISATION||AGO')
  rows~append('AU.DIO|AU|DEFENCE INTELLIGENCE ORGANISATION||DIO')
  rows~append('AU.ONI|AU|OFFICE OF NATIONAL INTELLIGENCE||ONI')
  rows~append('AU.ACIC|AU|AUSTRALIAN CRIMINAL INTELLIGENCE COMMISSION|ACIC|')
  rows~append('AU.AFP|AU|AUSTRALIAN FEDERAL POLICE||AFP')
  rows~append('AU.AUSTRAC|AU|AUSTRALIAN TRANSACTION REPORTS AND ANALYSIS CENTRE|AUSTRAC|')
  rows~append('AU.CIC-A|AU|COMBINED INTELLIGENCE CENTRE AUSTRALIA|CIC-A|')
  rows~append('US.CIA|US|CENTRAL INTELLIGENCE AGENCY||CIA')
  rows~append('US.NSA|US|NATIONAL SECURITY AGENCY||NSA')
  rows~append('US.NGA|US|NATIONAL GEOSPATIAL INTELLIGENCE AGENCY||NGA')
  rows~append('US.NRO|US|NATIONAL RECONNAISSANCE OFFICE||NRO')
  rows~append('US.DIA|US|DEFENSE INTELLIGENCE AGENCY||DIA')
  rows~append('US.FBI|US|FEDERAL BUREAU OF INVESTIGATION||FBI')
  rows~append('US.ODNI|US|OFFICE OF THE DIRECTOR OF NATIONAL INTELLIGENCE||ODNI')
  rows~append('GB.GCHQ|GB|GOVERNMENT COMMUNICATIONS HEADQUARTERS|GCHQ|')
  rows~append('GB.SIS|GB|SECRET INTELLIGENCE SERVICE|MI6|SIS')
  rows~append('GB.MI5|GB|MI5 SECURITY SERVICE|MI5|')
  rows~append('GB.DI|GB|||DI')
  rows~append('CA.CSIS|CA|CANADIAN SECURITY INTELLIGENCE SERVICE|CSIS|')
  rows~append('CA.CSE|CA|COMMUNICATIONS SECURITY ESTABLISHMENT||CSE')
  rows~append('NZ.NZSIS|NZ|NEW ZEALAND SECURITY INTELLIGENCE SERVICE|NZSIS|')
  rows~append('NZ.GCSB|NZ|GOVERNMENT COMMUNICATIONS SECURITY BUREAU|GCSB|')
  rows~append('UNRESOLVED.CIC||CIC ALIAS UNRESOLVED||CIC')
  return rows
::method match
  use strict arg data
  if \data~isA(.String) then return .array~new
  if data~length>262144 then return .array~new
  norm=' '||data~upper~translate(' ', ',;:()[]<>"`!?./\=-_'||'27 09 0a 0d'x,' ')~space||' '
  raw=' '||data~translate(' ', ',;:()[]<>"`!?./\=_'||'27 09 0a 0d'x,' ')~space||' '
  context=hasPhrase(norm,'INTELLIGENCE|NATIONAL SECURITY|GOVERNMENT AGENCY|DEFENCE AGENCY|DEFENSE AGENCY|CLASSIFIED BRIEFING')
  out=.array~new
  do row over self~records
    parse var row id '|' country '|' long '|' exact '|' qualified
    found=0
    if long<>'' & id\=='UNRESOLVED.CIC' then do
      if hasPhrase(norm,long) then do
        found=1
        /* Consume exact full names before shorter overlapping names. */
        norm=norm~changeStr(' '||long||' ','  ')
      end
    end
    if exact<>'' then found=found | hasPhrase(raw,exact)
    if qualified<>'' & context then found=found | hasPhrase(raw,qualified)
    if found then out~append(id)
  end
  return out~sort
