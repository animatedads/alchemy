/* Wifi.cls - optional WiFi/WLC overloadable classes, v2.0.
   Architecture: Tom Dyer. Code: Muse, 28 Dec 2026.
   Models: 2960 L2, 3560/3750 L3, 9800 WLC IOS XE,
   AireOS 5508 non-IOS syntax. Core gates wrong-model named. */

::class Wlan public
::method init
  expose ssid vlan groupName visible
  use arg ssid, vlan, groupName
  visible = .true
  if groupName = "" | groupName = .nil then groupName = "default"
::method ssid; expose ssid; return ssid
::method vlan; expose vlan; return vlan
::method groupName; expose groupName; return groupName

::class AccessPoint public subclass NetworkEndpoint
::method init
  expose mode joinedWlc ssidVisible throughput channel width
  use arg name, mac, ip, mode
  self~init:super(name, mac, ip, 1, "Access Point", "CAPWAP")
  if mode = "" | mode = .nil then mode = "local"
  joinedWlc = ""; ssidVisible = .false; throughput = 0
  channel = 36; width = 80
::method mode; expose mode; return mode
::method setMode; expose mode; use arg mode
::method ssidVisible; expose ssidVisible; return ssidVisible
::method "ssidVisible="; expose ssidVisible; use arg ssidVisible
::method throughput; expose throughput; return throughput
::method "throughput="; expose throughput; use arg throughput
::method setRf
  expose channel width; use arg channel, width

::class Wlc9800 public
::method init
  expose name wlans apGroups tags policyTags siteTags rfTags
  use arg name
  if name = "" then name = "WLC9800"
  wlans = .directory~new; apGroups = .directory~new
  tags = .directory~new; policyTags = .directory~new
  siteTags = .directory~new; rfTags = .directory~new
::method name; expose name; return name
::method addWlan
  expose wlans; use arg ssid, vlan, groupName
  wlans[ssid] = .Wlan~new(ssid, vlan, groupName)
  return "wlan" ssid "vlan" vlan "group" groupName
::method addApGroup
  expose apGroups; use arg groupName, ssid
  apGroups[groupName] = ssid
  return "ap group" groupName ssid
::method setTag
  expose tags; use arg apName, tag
  tags[apName] = tag
  return "ap tag" apName tag
::method rfPlan
  use arg ap, neighbours, width
  base = 866
  if width = 40 then base = 400
  if width = 20 then base = 200
  penalty = neighbours * 90
  if width = 80, neighbours > 2 then penalty = penalty + 300
  tput = max(10, base - penalty)
  ap~throughput = tput
  return "Auto-RF channel width" width "MHz interference neighbours" -
    neighbours "throughput" tput "Mbps"
::method assignWlan
  expose wlans apGroups tags
  use arg ap, groupName
  if \tags~hasIndex(ap~name) then do
    ap~ssidVisible = .false
    return "% 9800 tag soup: AP" ap~name "missing tag, broadcasts nothing"
  end
  if \apGroups~hasIndex(groupName) then do
    ap~ssidVisible = .false
    return "% WLAN/AP group" groupName "invisible SSID (no group mapping)"
  end
  ap~ssidVisible = .true
  return "SSID" apGroups[groupName] "visible group" groupName
::method joinAp
  use arg ap, opts
  /* opts directory: option43, dns, udpBlocked, clockSkew,
     certValid, switchMode, group */
  if opts["udpBlocked"] then -
    return "% CAPWAP join failed: UDP 5246/5247 blocked"
  if opts["clockSkew"] > 300 | \opts["certValid"] then -
    return "% CAPWAP DTLS fail: cert/clock skew" opts["clockSkew"] "s"
  if opts["option43"] = "", opts["dns"] = "" then -
    return "% CAPWAP discovery failed: no DHCP option43 hex, no DNS CISCO-CAPWAP-CONTROLLER"
  discovery = "DNS" opts["dns"]
  if opts["option43"] \= "" then -
    discovery = "DHCP option43 hex" opts["option43"]
  if ap~mode = "flexconnect", opts["switchMode"] = "access" then -
    return "% FlexConnect AP on access port: full bars, no traffic (trunk required)"
  if ap~mode = "local", opts["switchMode"] = "trunk" then -
    return "% Local AP on trunk mismatch: full bars, no traffic"
  wlanVerdict = self~assignWlan(ap, opts["group"])
  if wlanVerdict~pos("%") > 0 then -
    return "CAPWAP joined via" discovery "but" wlanVerdict
  return "CAPWAP joined via" discovery wlanVerdict

::class AireOs5508 public
::method init
  expose name wlans
  use arg name
  if name = "" then name = "AIREOS5508"
  wlans = .directory~new
::method name; expose name; return name
::method cli
  expose wlans
  use arg line
  toks = line~makeArray(" ")
  select
    when line~left(9) = "show wlan" then do
      o = "WLAN ID  SSID"
      do ssid over wlans~allIndexes~sort
        o = o || "0a"x || wlans[ssid]~vlan ssid
      end
      return o
    end
    when line~left(11) = "config wlan" then do
      wlans[toks[4]] = .Wlan~new(toks[4], toks[3], "default")
      return "WLAN" toks[4] "created (AireOS syntax)"
    end
    when line~left(4) = "show" then -
      return "% AireOS: unknown show (non-IOS syntax; try show wlan summary)"
    otherwise return "% AireOS syntax error:" line
  end

::requires "NetworkEndpoint.cls"
