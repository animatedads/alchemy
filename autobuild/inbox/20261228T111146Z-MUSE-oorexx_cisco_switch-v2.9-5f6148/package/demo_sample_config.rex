/* demo_sample_config.rex - load Tom sample, show run, traffic. */
sw = .CiscoSwitch~new
sw~registerAaa(.AaaService~new); sw~registerWebGui(.WebGuiStub~new)
say sw~importConfigFile("fixtures/sample-running-config.txt")
say "--- show running-config (semantic round-trip source) ---"
say sw~runningConfig
say sw~hardeningAudit
phone = .NetworkEndpoint~new("PHONE1","0200.5555.0001","10.0.20.50",20,"Phone","VoIP")
host = .NetworkEndpoint~new("HOST1","0200.5555.0002","10.0.10.50",10,"Host","PC")
c1 = .NetworkConnector~new; c1~connect(phone, sw~port(1), .NetworkConnector~copper)
c2 = .NetworkConnector~new; c2~connect(host, sw~port(2), .NetworkConnector~copper)
say "phone voice frame:" phone~sendFrame("0200.5555.0002","voice-rtp")
say "host data frame:" host~sendFrame("0200.5555.0001","host-data")
say "EDGE-IN telnet from internet permit?" sw~aclCheck("EDGE-IN","tcp","198.51.100.9","203.0.113.2",23)
router = .Router~new("EDGE")
rin = router~addInterface("GigabitEthernet0/0","0200.6666.0001","10.0.10.1","255.255.255.0",10)
rout = router~addInterface("GigabitEthernet0/1","0200.6666.0002","203.0.113.2","255.255.255.252",1)
router~addRoute("0.0.0.0","0.0.0.0","203.0.113.1","GigabitEthernet0/1")
router~enableNat("GigabitEthernet0/0","GigabitEthernet0/1")
say router~packetTest("10.0.10.50","203.0.113.80","tcp","GigabitEthernet0/0",443)
say router~showNatTranslations
::requires "CiscoSwitch.cls"
::requires "NetworkEndpoint.cls"
::requires "NetworkDevices.cls"
::requires "Aaa.cls"
::requires "WebGui.cls"
