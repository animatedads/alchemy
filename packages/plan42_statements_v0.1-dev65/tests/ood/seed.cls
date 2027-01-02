/* A shop with something in it, for the tests of the screens */
::routine seed public
  folder = "/home/rexx/data"
  call SysMkDir folder
  call value "APP_DATA", folder, "ENVIRONMENT"
  lists = appLists(folder)
  do line over .array~of("Lavender candle;9.5;5", "Oat and honey soap;4.25;5", "Winter gift set;24;9")
    parse var line name ";" price ";" stock
    n = lists["products"]~add(name, price)
    lists["products"]~act(n, "restock", stock)
  end
  lists["customers"]~add("Ann Archer", "ann@x.org")
  lists["customers"]~add("Bob Byre", "bob@x.org")
  lists["orders"]~add(1, "Leave it next door")
  lists["orders"]~add(2, "Birthday present")
  lists["order products"]~add(1, 3, 2)
  lists["order products"]~add(2, 3, 1)
  accounts = .Accounts~new(folder"/accounts.txt", lists)
  accounts~rounds = 150
  accounts~add("boss", "shop owner", "boss password 1")
  accounts~add("ann@x.org", "customer", "ann password 1", 1)
  return ""
::requires "pages.cls"
::requires "signin.cls"
