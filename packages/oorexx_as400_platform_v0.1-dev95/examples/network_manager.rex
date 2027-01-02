/* network_manager.rex HOST PORT COMMUNITY - the objects of oorexx_snmp look at a system.  Architecture: Tom Dyer.  Code: Claude (Opus 5.6). */
use arg host = "127.0.0.1", port = 1161, community = "public"; if .syscargs~items = 3 then do; host = .syscargs[1]; port = .syscargs[2]; community = .syscargs[3]; end
map = .SnmpImplementationMapLoader~new~loadFile(.File~new(.context~package~findClass("SnmpAgent")~package~name)~parentFile~parent"/maps/ietf_minimal.json")
router = .SnmpAgent~new(host, .SnmpSession~new(.SnmpWireTransport~new(.SnmpHostLink~new(host, port), map, community), map), map)
say router~name "-" router~description; say "contact:" router~sysContact
do line over router~interfaces; say "  " line~description~left(12) "is to be" line~adminStatus~left(5) "and is" line~operStatus; end
::requires "Snmp.cls"
::requires "SnmpWire.cls"
::requires "SnmpHostLink.cls"
