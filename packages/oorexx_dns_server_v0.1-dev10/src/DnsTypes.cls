/* DNS RR type registry: IANA DNS parameters, 2026-12-03.
   Type names and numeric IDs are data facts; no dependency on a live registry. */
::class DnsTypes public
::method init class
  expose codes names
  codes=.directory~new
  names=.directory~new
  codes["A"]=1
  names["1"]="A"
  codes["NS"]=2
  names["2"]="NS"
  codes["MD"]=3
  names["3"]="MD"
  codes["MF"]=4
  names["4"]="MF"
  codes["CNAME"]=5
  names["5"]="CNAME"
  codes["SOA"]=6
  names["6"]="SOA"
  codes["MB"]=7
  names["7"]="MB"
  codes["MG"]=8
  names["8"]="MG"
  codes["MR"]=9
  names["9"]="MR"
  codes["NULL"]=10
  names["10"]="NULL"
  codes["WKS"]=11
  names["11"]="WKS"
  codes["PTR"]=12
  names["12"]="PTR"
  codes["HINFO"]=13
  names["13"]="HINFO"
  codes["MINFO"]=14
  names["14"]="MINFO"
  codes["MX"]=15
  names["15"]="MX"
  codes["TXT"]=16
  names["16"]="TXT"
  codes["RP"]=17
  names["17"]="RP"
  codes["AFSDB"]=18
  names["18"]="AFSDB"
  codes["X25"]=19
  names["19"]="X25"
  codes["ISDN"]=20
  names["20"]="ISDN"
  codes["RT"]=21
  names["21"]="RT"
  codes["NSAP"]=22
  names["22"]="NSAP"
  codes["NSAP-PTR"]=23
  names["23"]="NSAP-PTR"
  codes["SIG"]=24
  names["24"]="SIG"
  codes["KEY"]=25
  names["25"]="KEY"
  codes["PX"]=26
  names["26"]="PX"
  codes["GPOS"]=27
  names["27"]="GPOS"
  codes["AAAA"]=28
  names["28"]="AAAA"
  codes["LOC"]=29
  names["29"]="LOC"
  codes["NXT"]=30
  names["30"]="NXT"
  codes["EID"]=31
  names["31"]="EID"
  codes["NIMLOC"]=32
  names["32"]="NIMLOC"
  codes["SRV"]=33
  names["33"]="SRV"
  codes["ATMA"]=34
  names["34"]="ATMA"
  codes["NAPTR"]=35
  names["35"]="NAPTR"
  codes["KX"]=36
  names["36"]="KX"
  codes["CERT"]=37
  names["37"]="CERT"
  codes["A6"]=38
  names["38"]="A6"
  codes["DNAME"]=39
  names["39"]="DNAME"
  codes["SINK"]=40
  names["40"]="SINK"
  codes["OPT"]=41
  names["41"]="OPT"
  codes["APL"]=42
  names["42"]="APL"
  codes["DS"]=43
  names["43"]="DS"
  codes["SSHFP"]=44
  names["44"]="SSHFP"
  codes["IPSECKEY"]=45
  names["45"]="IPSECKEY"
  codes["RRSIG"]=46
  names["46"]="RRSIG"
  codes["NSEC"]=47
  names["47"]="NSEC"
  codes["DNSKEY"]=48
  names["48"]="DNSKEY"
  codes["DHCID"]=49
  names["49"]="DHCID"
  codes["NSEC3"]=50
  names["50"]="NSEC3"
  codes["NSEC3PARAM"]=51
  names["51"]="NSEC3PARAM"
  codes["TLSA"]=52
  names["52"]="TLSA"
  codes["SMIMEA"]=53
  names["53"]="SMIMEA"
  codes["DELEGPARAM"]=54
  names["54"]="DELEGPARAM"
  codes["HIP"]=55
  names["55"]="HIP"
  codes["NINFO"]=56
  names["56"]="NINFO"
  codes["RKEY"]=57
  names["57"]="RKEY"
  codes["TALINK"]=58
  names["58"]="TALINK"
  codes["CDS"]=59
  names["59"]="CDS"
  codes["CDNSKEY"]=60
  names["60"]="CDNSKEY"
  codes["OPENPGPKEY"]=61
  names["61"]="OPENPGPKEY"
  codes["CSYNC"]=62
  names["62"]="CSYNC"
  codes["ZONEMD"]=63
  names["63"]="ZONEMD"
  codes["SVCB"]=64
  names["64"]="SVCB"
  codes["HTTPS"]=65
  names["65"]="HTTPS"
  codes["DSYNC"]=66
  names["66"]="DSYNC"
  codes["HHIT"]=67
  names["67"]="HHIT"
  codes["BRID"]=68
  names["68"]="BRID"
  codes["UNECE"]=69
  names["69"]="UNECE"
  codes["ISO"]=70
  names["70"]="ISO"
  codes["SPF"]=99
  names["99"]="SPF"
  codes["UINFO"]=100
  names["100"]="UINFO"
  codes["UID"]=101
  names["101"]="UID"
  codes["GID"]=102
  names["102"]="GID"
  codes["UNSPEC"]=103
  names["103"]="UNSPEC"
  codes["NID"]=104
  names["104"]="NID"
  codes["L32"]=105
  names["105"]="L32"
  codes["L64"]=106
  names["106"]="L64"
  codes["LP"]=107
  names["107"]="LP"
  codes["EUI48"]=108
  names["108"]="EUI48"
  codes["EUI64"]=109
  names["109"]="EUI64"
  codes["NXNAME"]=128
  names["128"]="NXNAME"
  codes["TKEY"]=249
  names["249"]="TKEY"
  codes["TSIG"]=250
  names["250"]="TSIG"
  codes["IXFR"]=251
  names["251"]="IXFR"
  codes["AXFR"]=252
  names["252"]="AXFR"
  codes["MAILB"]=253
  names["253"]="MAILB"
  codes["MAILA"]=254
  names["254"]="MAILA"
  codes["ANY"]=255
  names["255"]="ANY"
  codes["URI"]=256
  names["256"]="URI"
  codes["CAA"]=257
  names["257"]="CAA"
  codes["AVC"]=258
  names["258"]="AVC"
  codes["DOA"]=259
  names["259"]="DOA"
  codes["AMTRELAY"]=260
  names["260"]="AMTRELAY"
  codes["RESINFO"]=261
  names["261"]="RESINFO"
  codes["WALLET"]=262
  names["262"]="WALLET"
  codes["CLA"]=263
  names["263"]="CLA"
  codes["IPN"]=264
  names["264"]="IPN"
  codes["TA"]=32768
  names["32768"]="TA"
  codes["DLV"]=32769
  names["32769"]="DLV"
  codes["DELEG"]=61440
  names["61440"]="DELEG"
::method code class unguarded
  expose codes
  use strict arg token
  token=translate(token)
  if codes~hasIndex(token) then return codes[token]
  if left(token,4) == "TYPE" then token=substr(token,5)
  if token == "" | verify(token,"0123456789") > 0 then return .nil
  if length(token) > 5 then return .nil
  value=token+0
  if value < 0 | value > 65535 then return .nil
  return value
::method mnemonic class unguarded
  expose names
  use strict arg code
  if names~hasIndex(code) then return names[code]
  return "TYPE" || code
::method dataType class unguarded
  use strict arg typ
  if typ < 1 | typ >= 65535 | typ = 41 then return .false
  if typ>=100 & typ<=103 then return .false
  if typ >= 128 & typ <= 255 then return .false
  if typ >= 61440 & typ < 65280 then return .false
  return .true
::method specialSemantics class unguarded
  /* These cannot be published as fully authoritative data until their
     zone-cut, alias or authenticated denial semantics are installed.
     Exact data-mode qualification is isolated to lab snapshots. */
  use strict arg typ
  return wordpos(typ,"24 30 39 43 46 47 48 50 51 54 59 60 32768 32769") > 0
