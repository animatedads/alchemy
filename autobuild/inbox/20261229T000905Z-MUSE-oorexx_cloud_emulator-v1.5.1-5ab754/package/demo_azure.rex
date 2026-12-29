/* demo_azure.rex - customer sets up Azure wrong, fixes it.
   Architecture: Tom Dyer. */
say "=== Azure: hub, spokes, and the traps ==="
c = .AzureCloud~new("customer-sub", "uksouth", "customer-admin")
say c~cli('az group create --name rg-prod --location uksouth')
say c~cli('az network vnet create --resource-group rg-prod --name hub --address-prefix 10.0.0.0/16')
say c~cli('az network vnet subnet create --resource-group rg-prod --vnet-name hub --name web --address-prefix 10.0.1.0/24')
say c~cli('az network nsg create --resource-group rg-prod --name web-nsg')
say c~cli('az network nsg rule create --resource-group rg-prod --nsg-name web-nsg --name ssh-office --priority 100 --direction Inbound --access Allow --protocol Tcp --source-address-prefix 198.51.100.0/24 --destination-address-prefix * --destination-port-range 22')
say c~attachNsgSubnet("web", "web-nsg")
say c~cli('az vm create --resource-group rg-prod --name web1 --subnet web --ip 10.0.1.10 --public-ip 20.0.0.10 --public-ip-sku Standard')
say "ssh from internet:" c~evaluate("203.0.113.9", "20.0.0.10", "tcp", 22)
say "ssh from office:  " c~evaluate("198.51.100.7", "20.0.0.10", "tcp", 22)
say "-- someone adds a NIC NSG with a deny; both must allow --"
say c~createNsg("rg-prod", "nic-nsg")
say c~nsgRule("nic-nsg", 100, "deny-ssh", "in", "deny", "tcp", "*", "*", "22")
say c~attachNsgNic("web1", "nic-nsg")
say "ssh from office:  " c~evaluate("198.51.100.7", "20.0.0.10", "tcp", 22)
say c~detachNsgNic("web1")
say "-- old Basic public IP on the app box: open to the world --"
say c~createSubnetAz("rg-prod", "hub", "app", "10.0.2.0/24")
say c~createVm("rg-prod", "app1", "app", "10.0.2.10")
say c~createPublicIp("rg-prod", "app-pip", "Basic", "20.0.0.20", "app1")
say "rdp from internet:" c~evaluate("203.0.113.9", "20.0.0.20", "tcp", 3389)
do f over c~audit; say " " f; end
say "-- spokes: peering is non-transitive --"
say c~createVnet("rg-prod", "spokeA", "10.1.0.0/16")
say c~createVnet("rg-prod", "spokeB", "10.2.0.0/16")
say c~createSubnetAz("rg-prod", "spokeA", "sa", "10.1.1.0/24")
say c~createSubnetAz("rg-prod", "spokeB", "sb", "10.2.1.0/24")
say c~createVm("rg-prod", "a1", "sa", "10.1.1.10")
say c~createVm("rg-prod", "b1", "sb", "10.2.1.10")
say c~createPeering("hub", "spokeA", "no")
say c~createPeering("hub", "spokeB", "no")
say "spoke to spoke:   " c~evaluate("10.1.1.10", "10.2.1.10", "tcp", 443)
say "-- storage: container public, account switch off --"
say c~cli('az storage account create --resource-group rg-prod --name custstore --public-network-access Disabled --allow-blob-public-access true')
say c~storageContainer("custstore", "pub", "blob")
say "anonymous read:   " c~storageGet("custstore", "pub", "anonymous")
say "journal last:" c~journal[c~journal~items]
exit 0
::requires "Azure.cls"
