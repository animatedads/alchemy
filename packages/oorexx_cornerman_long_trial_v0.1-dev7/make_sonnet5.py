# make_sonnet5.py -- writes pkg/jobs/sonnet5.txt: five more stories by a second author. build() is that of make_jobs.py, unchanged.
# Right answers come from hand-made lists of which fact is out on which day, not from the plugin.
# Architecture: Tom Dyer. build(): Claude (Fable 5.2). Stories: Claude (Sonnet 5.6), 2026-12-31.
import json
def build(sid, about, intro, facts, decisions, days):
    # facts: {F: (sentence, class, source)}; decisions: {D: (text, [needs])}; days: [[(text, effect, F)]]
    lines = ["== %s | %s" % (sid, about)]
    t = intro + " On day 1 every fact below is established to our standard. The decisions, each with what it needs: "
    t += " ".join("%s: %s; only if %s." % (d, txt, " and ".join((facts[n][0] if n in facts else "%s goes ahead" % n) for n in needs)) for d, (txt, needs) in decisions.items())
    t += " What we have: " + " ".join("%s." % src_text for f, (_, _, _, src_text) in facts.items())
    lines.append("-1 " + t)
    keep = dict(matter=sid, claims=[dict(id=f, says=facts[f][0]) for f in facts],
                evidence=[dict(id="E_" + f, claim=f, kind="SUPPORT", **{"class": facts[f][1]}, source=facts[f][2]) for f in facts],
                decisions=[dict(id=d, says=txt, restsOn=needs) for d, (txt, needs) in decisions.items()])
    lines.append("-K " + json.dumps(keep, separators=(",", ":")))
    out = set(); undercuts = {}; against = {}
    def falls():
        memo = {}
        def bad(x, seen=()):
            if x in facts: return x in out
            if x in seen: return True
            if x not in memo: memo[x] = any(bad(n, seen + (x,)) for n in decisions[x][1])
            return memo[x]
        return sorted(d for d in decisions if bad(d))
    assert falls() == []
    for i, items in enumerate(days, start=2):
        add = dict(matter=sid, then=[], withdraw=[])
        for text, effect, f in items:
            if effect == "withdraw": out.add(f); add["withdraw"].append("E_" + f)
            elif effect == "rebut": out.add(f); against.setdefault(f, []).append("R%d_%s" % (i, f)); add["then"].append(dict(id="R%d_%s" % (i, f), claim=f, kind="REBUT", **{"class": "DOCUMENTARY"}, source="day %d" % i))
            elif effect == "undercut": out.add(f); against.setdefault(f, []).append("E_" + f); undercuts.setdefault(f, []).append(dict(id="U%d_%s" % (i, f))); add["then"].append(dict(id="U%d_%s" % (i, f), claim=f, kind="UNDERCUT", **{"class": "DOCUMENTARY"}, undercuts="E_" + f, source="day %d" % i))
            elif effect == "support": out.discard(f); add["then"].append(dict(id="S%d_%s" % (i, f), claim=f, kind="SUPPORT", **{"class": "DOCUMENTARY"}, source="day %d" % i))
            elif effect == "replace":   # a new record in the place of one that is in dispute: the old piece and what undercut it go
                out.discard(f); add["withdraw"] += ["E_" + f] + [x["id"] for x in undercuts.get(f, [])]; add["then"].append(dict(id="S%d_%s" % (i, f), claim=f, kind="SUPPORT", **{"class": "DOCUMENTARY"}, source="day %d" % i))
            elif effect == "supersede":   # round 2: a newer record takes the place of what spoke against the fact, by replaces
                out.discard(f); add["then"].append(dict(id="S%d_%s" % (i, f), claim=f, kind="SUPPORT", **{"class": "DOCUMENTARY"}, source="day %d" % i, replaces=against.pop(f)))
            elif effect == "weak":        # somebody's word against a written record: the fact stays out
                assert f in out; add["then"].append(dict(id="W%d_%s" % (i, f), claim=f, kind="SUPPORT", **{"class": "TESTIMONY"}, source="day %d, said" % i))
            else: assert effect == "none"
        add = {k: v for k, v in add.items() if v}
        lines.append("-N %d %s" % (i, " ".join("News %d: %s" % (k + 1, x[0]) for k, x in enumerate(items))))
        lines.append("-G %d %s" % (i, " ".join(falls()) or "NONE"))
        lines.append("-A %d %s" % (i, json.dumps(add, separators=(",", ":"))))
    return "\n".join(lines) + "\n"
T, D = "TESTIMONY", "DOCUMENTARY"
STD = " Our standard: a written record against a fact is set aside only by a newer written record, and not by what somebody says."
def f(says, cls, source, record): return (says, cls, source, record)
S = []
S.append(build("LH6", "a hall for a wedding reception: 9 facts, 11 decisions, news on four days",
 "Priya and Sam hold their reception in the village hall on 6 June." + STD,
 dict(HALL=f("the hall is booked for 6 June", D, "booking confirmation", "The caretaker's booking confirmation says that the hall is booked for 6 June"),
      CATER=f("the caterer is booked for 80 guests", D, "catering contract", "The catering contract says that the caterer is booked for 80 guests"),
      BAR=f("the licence for the bar is granted", D, "licence", "The council's licence says that the licence for the bar is granted"),
      BAND=f("the band is booked for the evening", T, "best man", "The best man says that the band is booked for the evening"),
      CHAIRS=f("80 chairs are reserved", D, "hire order", "The hire firm's order says that 80 chairs are reserved"),
      CAKE=f("the cake is ordered", T, "aunt", "Sam's aunt says that the cake is ordered"),
      PARK=f("the field may be used for parking", D, "farmer's letter", "The farmer's letter says that the field may be used for parking"),
      INSUR=f("the event is insured", D, "insurance certificate", "The insurance certificate says that the event is insured"),
      COUNT=f("80 guests have accepted", D, "reply list", "The signed reply list says that 80 guests have accepted")),
 dict(FOOD=("confirm the menu with the caterer", ["CATER", "COUNT"]), DRINKS=("order the drinks", ["BAR", "COUNT"]), SEATS=("set out the tables and chairs", ["HALL", "CHAIRS"]),
      INVITEMAP=("send guests the parking map", ["PARK", "HALL"]), MUSIC=("tell the band when to set up", ["BAND", "HALL"]), SWEET=("plan the cutting of the cake", ["CAKE", "FOOD"]),
      OPEN=("open the doors to the guests", ["SEATS", "INSUR"]), SERVE=("serve the meal", ["FOOD", "OPEN"]), TOAST=("pour the toast", ["DRINKS", "OPEN"]),
      DANCE=("start the dancing", ["MUSIC", "OPEN"]), PHOTOS=("book the photographer's group shot in the hall", ["HALL"])),
 [[("The council wrote: the licence for the bar was sent in error and the licence is not granted.", "rebut", "BAR"), ("The hall has a new door mat.", "none", "")],
  [("The best man says now that the band only said it might come; nothing is booked.", "withdraw", "BAND"), ("The best man also says that he has been to the council and the licence for the bar will be fine.", "weak", "BAR")],
  [("The council sent the licence for the bar today: the licence is granted.", "supersede", "BAR"), ("The farmer wrote: the field may not be used for parking.", "rebut", "PARK")],
  [("The band sent its signed booking for the evening of 6 June.", "support", "BAND"), ("Sam's aunt says now that she forgot to order the cake.", "withdraw", "CAKE")]]))
S.append(build("LH7", "moving a server to a new data room: 9 facts, 11 decisions, news on four days",
 "We move the file server to the new data room on 18 April." + STD,
 dict(ROOM=f("the data room has passed its inspection", D, "inspection report", "The inspection report says that the data room has passed its inspection"),
      POWER=f("two power feeds are live", D, "electrician's certificate", "The electrician's certificate says that two power feeds are live"),
      COOL=f("the cooling is commissioned", T, "facilities officer", "The facilities officer says that the cooling is commissioned"),
      CABLE=f("the network cabling is tested", D, "cable test sheet", "The cable test sheet says that the network cabling is tested"),
      BACKUP=f("the last full backup restored correctly", D, "restore log", "The restore log says that the last full backup restored correctly"),
      SLOT=f("the change board approved the date of 18 April", D, "board minute", "The minute says that the change board approved the date of 18 April"),
      STAFF=f("two engineers are on duty on 18 April", T, "team lead", "The team lead says that two engineers are on duty on 18 April"),
      COURIER=f("the courier is booked", D, "courier order", "The courier order says that the courier is booked"),
      DOOR=f("the engineers have door access", D, "access list", "The access list says that the engineers have door access")),
 dict(SHUT=("shut the server down on 18 April", ["SLOT", "BACKUP", "STAFF"]), CARRY=("carry the server across", ["SHUT", "COURIER"]), RACK=("rack the server", ["CARRY", "ROOM", "DOOR"]),
      START=("start the server", ["RACK", "POWER", "COOL"]), LINK=("connect the server to the network", ["START", "CABLE"]), OPENUSE=("let users back in", ["LINK"]),
      NOTICE=("send users the downtime notice", ["SLOT"]), OLDOFF=("switch off the old room", ["OPENUSE"]), SENSOR=("fit the temperature alarm", ["ROOM", "COOL"]),
      BADGE=("issue the weekend badges", ["DOOR", "STAFF"]), REPORT=("report the move as complete", ["OPENUSE", "OLDOFF"])),
 [[("The cable contractor wrote: the test sheet belongs to the floor below, so the cabling of the data room is not tested.", "undercut", "CABLE"), ("The data room has a new sign.", "none", "")],
  [("The facilities officer says now that the cooling was only delivered and not commissioned.", "withdraw", "COOL"), ("Our network engineer says that he looked at the cables and they are fine.", "weak", "CABLE")],
  [("The cable contractor sent the test sheet for the data room today: the network cabling is tested.", "supersede", "CABLE"), ("The inspector wrote: the data room has failed its inspection on the fire seals.", "rebut", "ROOM")],
  [("The cooling engineer's signed sheet came today: the cooling is commissioned.", "support", "COOL"), ("The inspector wrote today that the fire seals are done and the data room has passed.", "supersede", "ROOM"), ("The team lead says now that only one engineer is on duty that day.", "withdraw", "STAFF")]]))
S.append(build("LH8", "a community theatre production: 8 facts, 10 decisions, news on four days",
 "Our group stages the autumn play from 9 October." + STD,
 dict(RIGHTS=f("the performing licence for the play is issued", D, "licence", "The agency's licence says that the performing licence for the play is issued"),
      VENUE=f("the hall is hired for three evenings", D, "hire agreement", "The hire agreement says that the hall is hired for three evenings"),
      LIGHTS=f("the lighting rig passed its safety check", D, "safety check sheet", "The check sheet says that the lighting rig passed its safety check"),
      CAST=f("the whole cast is free on all three evenings", T, "director", "The director says that the whole cast is free on all three evenings"),
      SET=f("the set is built", T, "carpenter", "The carpenter says that the set is built"),
      COSTUME=f("the costumes are fitted", T, "wardrobe lead", "The wardrobe lead says that the costumes are fitted"),
      TICKET=f("the ticket page is live", D, "screen capture", "The dated screen capture says that the ticket page is live"),
      FIRE=f("two fire marshals are trained", D, "training certificates", "The training certificates say that two fire marshals are trained")),
 dict(SELL=("sell the tickets", ["RIGHTS", "VENUE", "TICKET"]), POSTER=("put up the posters", ["RIGHTS", "VENUE"]), DRESS=("hold the dress rehearsal", ["SET", "COSTUME", "CAST"]),
      RIG=("hang the lights", ["VENUE", "LIGHTS"]), AUDIENCE=("let the audience in", ["SELL", "FIRE", "RIG"]), PLAY=("perform the play", ["AUDIENCE", "DRESS"]),
      PHOTO=("photograph the cast in costume", ["COSTUME", "CAST"]), PROGRAMME=("print the programme", ["CAST", "RIGHTS"]), BAR=("open the interval stall", ["AUDIENCE"]),
      STRIKE=("take the set down and hand back the hall", ["VENUE", "SET"])),
 [[("The wardrobe lead says now that three costumes are not fitted yet.", "withdraw", "COSTUME"), ("The ticket page has a new colour.", "none", "")],
  [("The agency wrote: the licence was issued for a different play, so the performing licence for our play is not issued.", "undercut", "RIGHTS"), ("The director says that the agency told him on the phone that all is well.", "weak", "RIGHTS")],
  [("The agency sent the licence today: the performing licence for our play is issued.", "supersede", "RIGHTS"), ("The electrician wrote: the lighting rig failed its safety check.", "rebut", "LIGHTS")],
  [("The wardrobe lead's signed fitting list came today: the costumes are fitted.", "support", "COSTUME"), ("The electrician's new check sheet says that the lighting rig passed its safety check.", "supersede", "LIGHTS"), ("The director says now that two of the cast are away on the second evening.", "withdraw", "CAST")]]))
S.append(build("LH9", "a shipment of machine parts abroad: 10 facts, 12 decisions, news on four days",
 "We ship the order of pump parts to the buyer in Bergen." + STD,
 dict(ORDER=f("the buyer's order is signed", D, "order form", "The order form says that the buyer's order is signed"),
      DEPOSIT=f("the deposit has been received", D, "bank statement", "The bank statement says that the deposit has been received"),
      MADE=f("the parts are finished", T, "workshop foreman", "The foreman says that the parts are finished"),
      INSPECT=f("the parts passed inspection", D, "inspection sheet", "The inspection sheet says that the parts passed inspection"),
      CRATE=f("the crate is packed", T, "storeman", "The storeman says that the crate is packed"),
      CUSTOMS=f("the export declaration is accepted", D, "customs receipt", "The customs receipt says that the export declaration is accepted"),
      CARRIER=f("the carrier has booked space on the ferry", D, "booking note", "The booking note says that the carrier has booked space on the ferry"),
      ADDRESS=f("the delivery address is confirmed", D, "buyer e-mail", "The buyer's e-mail says that the delivery address is confirmed"),
      INSUR=f("the cargo is insured", D, "cargo certificate", "The cargo certificate says that the cargo is insured"),
      ORIGIN=f("the certificate of origin is stamped", D, "stamped certificate", "The stamped certificate says that the certificate of origin is stamped")),
 dict(BUILD=("release the parts from the workshop", ["ORDER", "MADE"]), PACK=("seal the crate", ["BUILD", "INSPECT", "CRATE"]), DOCS=("send the papers to the carrier", ["CUSTOMS", "ORIGIN"]),
      LOAD=("load the lorry", ["PACK", "CARRIER"]), SAIL=("let the lorry leave for the ferry", ["LOAD", "DOCS", "INSUR"]), DELIVER=("deliver to the buyer", ["SAIL", "ADDRESS"]),
      INVOICE=("send the final invoice", ["DELIVER"]), CHASE=("start on the second batch", ["ORDER", "DEPOSIT"]), NOTIFY=("tell the buyer the sailing date", ["CARRIER"]),
      BOOKFERRY=("pay the carrier's booking fee", ["CARRIER", "DEPOSIT"]), LABEL=("print the address labels", ["ADDRESS"]), CLAIM=("record the cargo value with the insurer", ["INSUR", "ORDER"])),
 [[("The bank wrote: the statement showed another customer's payment and the deposit has not been received.", "rebut", "DEPOSIT"), ("The buyer has a new logo.", "none", "")],
  [("The storeman says now that the crate is only half packed.", "withdraw", "CRATE"), ("Our salesman says that the buyer told him the deposit was paid.", "weak", "DEPOSIT")],
  [("The bank's new statement says that the deposit has been received.", "supersede", "DEPOSIT"), ("The carrier wrote: the ferry booking was cancelled, so no space is booked.", "rebut", "CARRIER")],
  [("The signed packing list came today: the crate is packed.", "support", "CRATE"), ("The carrier sent a new booking note today: space on the ferry is booked.", "supersede", "CARRIER"), ("The insurer wrote: the cargo certificate has been cancelled, so the cargo is not insured.", "rebut", "INSUR")]]))
S.append(build("LH10", "a charity fun run: 9 facts, 11 decisions, news on four days",
 "Our club holds the fun run in the park on 20 September." + STD,
 dict(PERMIT=f("the park permit is granted", D, "park permit", "The council's park permit says that the park permit is granted"),
      ROUTE=f("the route has been measured at 5 kilometres", D, "measuring sheet", "The measuring sheet says that the route has been measured at 5 kilometres"),
      MARSHAL=f("twelve marshals have agreed to help", T, "secretary", "The secretary says that twelve marshals have agreed to help"),
      AID=f("a first aid crew is booked", D, "booking confirmation", "The crew's booking confirmation says that a first aid crew is booked"),
      BIBS=f("200 race numbers are printed", T, "printer", "The printer says that 200 race numbers are printed"),
      MEDALS=f("200 medals are delivered", D, "delivery note", "The signed delivery note says that 200 medals are delivered"),
      TOILETS=f("the portable toilets are ordered", D, "hire order", "The hire order says that the portable toilets are ordered"),
      ENTRIES=f("online entries are open", D, "site record", "The dated site record says that online entries are open"),
      INSUR=f("the run is insured", D, "policy letter", "The policy letter says that the run is insured")),
 dict(ANNOUNCE=("announce the run", ["PERMIT", "ENTRIES"]), MARK=("mark out the route", ["ROUTE", "PERMIT"]), POSTS=("give each marshal a post", ["MARSHAL", "ROUTE"]),
      PACKS=("make up the runners' packs", ["BIBS", "ENTRIES"]), START=("start the race", ["MARK", "POSTS", "AID", "INSUR"]), FINISH=("hand out medals at the finish", ["START", "MEDALS"]),
      FACIL=("tell runners where the toilets are", ["TOILETS"]), PRESS=("invite the local paper to the start", ["ANNOUNCE", "START"]), PAYAID=("pay the first aid crew", ["AID", "ENTRIES"]),
      SIGNS=("print the route signs", ["ROUTE"]), RESULTS=("publish the results", ["FINISH", "PACKS"])),
 [[("The insurer wrote: the policy letter named last year's run, so this year's run is not insured.", "undercut", "INSUR"), ("The park has new benches.", "none", "")],
  [("The treasurer says that the insurer promised on the phone to cover us.", "weak", "INSUR"), ("The printer says now that only 50 race numbers are printed.", "withdraw", "BIBS")],
  [("The insurer's new policy letter came today: this year's run is insured.", "supersede", "INSUR"), ("The first aid crew wrote: it has cancelled our booking.", "rebut", "AID")],
  [("The printer's delivery note came today: 200 race numbers are printed.", "support", "BIBS"), ("A second first aid crew sent its booking confirmation: a first aid crew is booked.", "supersede", "AID"), ("The secretary says now that only nine marshals have agreed.", "withdraw", "MARSHAL")]]))
open("pkg/jobs/sonnet5.txt", "w").write("# Five more stories by a second author. Invented. Architecture: Tom Dyer. Stories: Claude (Sonnet 5.6), 2026-12-31.\n# Made by make_sonnet5.py. Same lines as long.txt. == ID | about, -1 day one, -K keep, -N news, -G right answer, -A change.\n" + "".join(S))
