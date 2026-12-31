# make_jobs.py -- writes jobs/long.txt from the two stories below, so that the text, the right reading and the right answers cannot differ.
# The right answers are worked out here, by hand-made lists of which fact is out on which day, and not by the plugin.
# Architecture: Tom Dyer. Stories and code: Claude (Fable 5.2), 2026-12-31.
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
L1 = build("LH1", "an office move: 10 facts, 12 decisions, news on four days",
 "We are moving the office to Canal Street.",
 dict(LEASE=("the new lease is signed", D, "lease", "The lease for Canal Street, signed by both sides on 2 January"),
      FLOOR=("the fire officer approved the floor plan", D, "fire officer letter", "The fire officer's letter of 3 January approves the floor plan"),
      NET=("the network on our floor is installed", T, "installer", "The installer says that the network on our floor is installed and tested"),
      MOVERS=("the movers are booked for 20 February", D, "booking confirmation", "The movers' booking confirmation for 20 February"),
      KEYS=("we have the keys", T, "landlord's agent", "The landlord's agent says that the keys are ready for us at his office"),
      POWER=("the power certificate is issued", D, "power certificate", "The power certificate for our floor, dated 4 January"),
      DESKS=("the desks are delivered", D, "delivery note", "The signed delivery note for 30 desks"),
      PHONE=("the telephone lines are switched", D, "provider e-mail", "The e-mail of the telephone provider that the lines are switched"),
      INSUR=("the insurance covers the new address", D, "policy schedule", "The policy schedule of the insurer that names Canal Street"),
      CLEAN=("the cleaning of the old office is booked", T, "cleaner", "The cleaner says that he has booked the old office for 22 February")),
 dict(PACK=("order the packing crates", ["MOVERS"]), MOVE=("move on 20 February", ["LEASE", "KEYS", "MOVERS", "POWER"]), SERVERS=("set up the servers in the new room", ["NET", "POWER"]),
      SEATING=("give every person a desk on the plan", ["FLOOR", "DESKS"]), STAFF=("tell the staff the date of the move", ["MOVE"]), CARDS=("print business cards with the new address", ["LEASE"]),
      PHONES=("tell customers the telephone numbers", ["PHONE"]), OPEN=("open the new office to visitors", ["MOVE", "SEATING", "INSUR"]), PARTY=("hold the opening party", ["OPEN"]),
      OLDKEYS=("give back the keys of the old office", ["MOVE", "CLEAN"]), MAIL=("have the post sent on to Canal Street", ["LEASE", "KEYS"]), BACKUP=("run the full backup on the new servers", ["SERVERS"])),
 [[("The installer says now that the network test he told us about was for the second floor. Our floor, the third, is not installed.", "withdraw", "NET")],
  [("The office of the fire officer wrote: the approval of 3 January was for an earlier floor plan, and the plan we use is not approved.", "rebut", "FLOOR"), ("The movers have a new company name; the booking is unchanged.", "none", "")],
  [("The installer's completion sheet for the third floor came today, signed: the network is installed and tested.", "support", "NET"), ("The landlord's agent says now that the keys are still with the last tenant; he does not have them.", "withdraw", "KEYS")],
  [("The agent gave us the keys this morning, and we signed the key receipt.", "support", "KEYS"), ("The cleaner says he cannot do the old office after all; nothing is booked.", "withdraw", "CLEAN")]])
L2 = build("LH2", "a product launch: 10 facts, 12 decisions, news on four days",
 "We are bringing the kettle K17 to the shops.",
 dict(SAFETY=("the kettle has its safety certificate", D, "safety certificate", "The safety certificate of the test house, dated 5 January"),
      STOCK=("5,000 kettles are in the warehouse", D, "count sheet", "The count sheet of the warehouse of 6 January shows 5,000 kettles"),
      PRICE=("the board approved the price", D, "board minutes", "The minutes of the board of 4 January approve the price"),
      BOX=("the packaging is printed", T, "printer", "The printer says that the packaging is printed"),
      MANUAL=("the manual is translated", T, "translator", "The translator says that the manual is translated into all five languages"),
      SITE=("the web page of the kettle is ready", T, "developer", "The developer says that the web page is ready"),
      SHOPS=("all three chains have ordered", D, "order letters", "The order letters of all three chains"),
      ADS=("the advertising slots are booked", D, "booking confirmation", "The booking confirmation of the agency for the advertising slots"),
      SUPPORT=("the support staff is trained", T, "trainer", "The trainer says that the support staff is trained"),
      RECALL=("the recall plan is filed", D, "filing receipt", "The receipt of the authority for the recall plan")),
 dict(SHIP=("send the kettles out of the warehouse", ["SAFETY", "STOCK", "BOX"]), LIST=("put the kettle into the web shop", ["SITE", "PRICE", "SAFETY"]), ANNOUNCE=("announce the kettle", ["LIST", "ADS"]),
      DELIVER=("deliver to the three chains", ["SHIP", "SHOPS"]), INVOICE=("invoice the chains", ["DELIVER"]), HOTLINE=("open the hotline", ["SUPPORT", "MANUAL"]),
      PRESS=("send the press release", ["ANNOUNCE"]), EXPORT=("offer the kettle abroad", ["MANUAL", "SAFETY", "RECALL"]), PROMO=("run the discount of the first week", ["PRICE", "ADS"]),
      REORDER=("order the second batch", ["SHOPS", "STOCK"]), BONUS=("pay the launch bonus to the sales team", ["DELIVER", "ANNOUNCE"]), INSERT=("print the leaflet that goes into the box", ["MANUAL", "BOX"])),
 [[("The printer says now that what he reported as printed was the test run of 200 boxes. The full run is not printed.", "withdraw", "BOX"), ("The warehouse manager is on holiday next week.", "none", "")],
  [("The test house wrote: the safety certificate of 5 January covers the 1.5 litre model only. The K17 is the 1.7 litre model.", "undercut", "SAFETY")],
  [("The delivery note for the full run of packaging came today, signed by our warehouse.", "support", "BOX"), ("One of the three chains took back its order, in a letter.", "rebut", "SHOPS")],
  [("The test house issued a new safety certificate today, and it names the K17 with 1.7 litres.", "replace", "SAFETY")]])
open("pkg/jobs/long.txt", "w").write("# What still stands, day after day? Invented. Architecture: Tom Dyer. Text and right answers: Claude (Fable 5.2), 2026-12-31.\n# Made by make_jobs.py. == ID | about   -1 day 1   -K the right reading of day 1   -N d the news of day d   -G d the decisions that fall after day d   -A d the right reading of the news\n" + L1 + L2)
# Round 2, 31 December 2026: a held-back story in which a newer record takes the place of an older one three times, and once somebody's
# word does not. Written after grounds v0.1-dev8 and before any call of round 2. long.txt is as it was sealed.
L3 = build("LH3", "a stand at a trade fair: 8 facts, 10 decisions, news on four days",
 "We are taking a stand at the trade fair in Leeds on 12 March. Our standard: a written record against a fact is set aside only by a newer written record, and not by what somebody says.",
 dict(SPACE=("the stand space is booked", D, "booking confirmation", "The organiser's booking confirmation for stand B14"),
      POWER=("the stand has a power connection", D, "order confirmation", "The organiser's order confirmation for a 3 kW connection"),
      VAN=("the van is hired for 11 March", D, "hire agreement", "The hire agreement for the van for 11 March"),
      DEMO=("the demo unit passed its electrical test", D, "test sheet", "The test sheet of the demo unit of 20 February: passed"),
      PRINT=("the brochures are printed", T, "printer", "The printer says that the brochures are printed"),
      HOTEL=("four hotel rooms are booked", D, "hotel confirmation", "The hotel's confirmation for four rooms"),
      PASSES=("the exhibitor passes are issued", D, "organiser e-mail", "The e-mail of the organiser with four exhibitor passes"),
      INSUR=("the stand is insured", D, "cover note", "The insurer's cover note for the fair")),
 dict(BUILD=("build the stand on 11 March", ["SPACE", "VAN"]), SHOW=("show the demo unit running", ["BUILD", "POWER", "DEMO"]), STAFF=("send our four people", ["HOTEL", "PASSES"]),
      HAND=("hand out the brochures", ["PRINT", "STAFF"]), TALK=("give the talk with the live demo", ["SHOW", "STAFF"]), INVITE=("invite customers to the stand", ["BUILD", "STAFF"]),
      DINNER=("book the customer dinner", ["INVITE"]), OPENDAY=("open the stand to visitors", ["BUILD", "INSUR", "STAFF"]), FILM=("film the demo for the web site", ["SHOW"]),
      LOAD=("load the demo unit into the van", ["VAN", "DEMO"])),
 [[("The organiser wrote: stand B14 was given to another firm by mistake, and our booking is not valid.", "rebut", "SPACE"), ("The fair has a new logo.", "none", "")],
  [("The organiser sent a new booking confirmation today: we have stand C02.", "supersede", "SPACE"), ("The test laboratory wrote: the test sheet of 20 February is for another unit, with another serial number.", "undercut", "DEMO")],
  [("Our technician says that he tested the demo unit himself yesterday, and that it is fine.", "weak", "DEMO"), ("The hotel wrote: it has cancelled two of the four rooms.", "rebut", "HOTEL")],
  [("The test laboratory sent the test sheet for our unit today, with our serial number: passed.", "supersede", "DEMO"), ("The hotel sent a new confirmation for four rooms.", "supersede", "HOTEL"), ("The insurer wrote: the cover note was issued in error and is withdrawn.", "rebut", "INSUR")]])
open("pkg/jobs/long3.txt", "w").write("# Round 2: a newer record in the place of an older one. Invented. Architecture: Tom Dyer. Text and right answers: Claude (Fable 5.2), 2026-12-31.\n# Made by make_jobs.py. Same lines as long.txt.\n" + L3)
# Round 3, 31 December 2026: two more held-back stories. Nothing in them changes its name or number when a newer record comes.
# Written after grounds v0.1-dev9 and the matter sheet, and before any call of round 3. long.txt and long3.txt are as sealed.
L4 = build("LH4", "a school trip: 9 facts, 11 decisions, news on four days",
 "Class 6 goes to York on 14 May.",
 dict(COACH=("the coach is booked for 14 May", D, "booking confirmation", "The coach firm's booking confirmation for 14 May"),
      CONSENT=("all 28 consent forms are signed", D, "consent forms", "The 28 signed consent forms in the office"),
      MUSEUM=("the museum visit is booked for 14 May", D, "booking letter", "The museum's booking letter for 28 pupils on 14 May at 11:00"),
      ADULTS=("four adults come with the group", T, "deputy head", "The deputy head says that four adults have agreed to come"),
      RISK=("the risk assessment is approved", D, "risk assessment", "The risk assessment, signed by the head on 2 May"),
      LUNCH=("the packed lunches are ordered", T, "kitchen", "The kitchen says that 32 packed lunches are ordered"),
      FIRSTAID=("a first aider with a valid certificate comes", D, "first aid certificate", "The first aid certificate of Mr Hall, valid to 2028"),
      FUNDS=("the trip is paid for", D, "bursar's statement", "The bursar's statement: all 28 payments received"),
      MEDS=("the medical list is up to date", D, "medical list", "The medical list of the class, dated 30 April")),
 dict(GO=("leave for York on 14 May", ["COACH", "CONSENT", "ADULTS", "RISK", "FIRSTAID"]), VISIT=("go into the museum", ["GO", "MUSEUM"]), EAT=("hand out the lunches at the museum", ["GO", "LUNCH"]),
      PAYCOACH=("pay the coach firm", ["COACH", "FUNDS"]), PAYMUSEUM=("pay the museum", ["MUSEUM", "FUNDS"]), LETTER=("send the parents the final letter with the times", ["GO", "VISIT"]),
      WALK=("do the walk on the city walls in the afternoon", ["GO", "MEDS"]), WORKSHEET=("print the museum worksheets", ["VISIT"]), PHOTO=("book the class photo at the museum", ["VISIT"]),
      REGISTER=("tell the office who is out of school", ["GO"]), COVER=("book the cover teachers for the day", ["ADULTS", "GO"])),
 [[("The museum wrote: our booking was entered for 14 June by mistake, and there is no place for us on 14 May.", "rebut", "MUSEUM"), ("The coach firm has a new telephone number.", "none", "")],
  [("The deputy head says now that one of the four adults cannot come; only three have agreed.", "withdraw", "ADULTS"), ("The first aid trainer wrote: the certificate of Mr Hall was issued for a course that he did not finish.", "undercut", "FIRSTAID")],
  [("The museum sent a new booking letter today: 28 pupils on 14 May at 11:00.", "supersede", "MUSEUM"), ("A parent, Mrs Reid, comes as the fourth adult; her signed volunteer form is in the office.", "support", "ADULTS")],
  [("The trainer sent Mr Hall's certificate for the course that he finished in March, valid to 2029.", "supersede", "FIRSTAID"), ("The bursar wrote: two of the 28 payments were returned by the bank.", "rebut", "FUNDS")]])
L5 = build("LH5", "a new payment provider for the web shop: 8 facts, 10 decisions, news on four days",
 "We move the web shop to the payment provider Paywell on 1 June. Our standard: a written record against a fact is set aside only by a newer written record, and not by what somebody says.",
 dict(CONTRACT=("the contract with Paywell is signed", D, "contract", "The contract with Paywell, signed on 3 May"),
      TESTS=("the test payments passed", D, "test report", "The test report of 6 May: all 40 test payments passed"),
      AUDIT=("the security audit of the live system is passed", D, "auditor's certificate", "The auditor's certificate of 5 May"),
      BANK=("the bank account is linked", D, "bank confirmation", "The bank's confirmation that the account is linked"),
      NOTICE=("notice is given to the old provider", D, "notice letter", "Our notice letter to the old provider, with its receipt"),
      TEXTS=("the checkout texts are translated", T, "translator", "The translator says that the checkout texts are done in all four languages"),
      TRAINED=("the support team is trained", T, "team lead", "The team lead says that the support team is trained"),
      REFUNDS=("refunds work on the new system", D, "refund test report", "The test report of 7 May for refunds: passed")),
 dict(SWITCH=("switch the shop to Paywell on 1 June", ["CONTRACT", "TESTS", "AUDIT", "BANK"]), OFFOLD=("switch the old provider off", ["SWITCH", "NOTICE"]), MAILCUST=("tell customers about the new checkout", ["SWITCH", "TEXTS"]),
      SUBS=("move the subscriptions", ["SWITCH", "REFUNDS"]), HELP=("open the help line for payment questions", ["TRAINED", "SWITCH"]), FEES=("book the lower fees into the budget", ["CONTRACT"]),
      ABROAD=("open the checkout in the four languages", ["TEXTS", "SWITCH"]), PAYOUT=("set the weekly payout", ["BANK", "SWITCH"]), SALE=("run the June sale", ["SWITCH", "MAILCUST"]),
      CLOSEOLD=("close the old merchant account", ["OFFOLD", "SUBS"])),
 [[("The auditor wrote: the certificate of 5 May was issued for the test system, and not for the live system.", "undercut", "AUDIT"), ("Paywell has a new account manager.", "none", "")],
  [("Our developer says that he looked at the live system himself, and that it is secure.", "weak", "AUDIT"), ("The translator says now that two of the four languages are not finished.", "withdraw", "TEXTS")],
  [("The auditor sent the certificate for the live system today.", "supersede", "AUDIT"), ("The tester wrote: refunds of more than 500 pounds fail on the new system.", "rebut", "REFUNDS")],
  [("The delivery note of the translator came with the files: all four languages are done.", "support", "TEXTS"), ("The tester sent a new report today: refunds of every size pass.", "supersede", "REFUNDS"), ("The old provider wrote: our notice went to the wrong address and is not valid.", "rebut", "NOTICE")]])
open("pkg/jobs/long45.txt", "w").write("# Round 3: two more held-back stories. Invented. Architecture: Tom Dyer. Text and right answers: Claude (Fable 5.2), 2026-12-31.\n# Made by make_jobs.py. Same lines as long.txt.\n" + L4 + L5)
# Round 4: the kettle and the payment provider once more, for a larger model. The text of both is as it was sealed.
open("pkg/jobs/long25.txt", "w").write("# Round 4: LH2 of long.txt and LH5 of long45.txt, not changed. Architecture: Tom Dyer. Text and right answers: Claude (Fable 5.2), 2026-12-31.\n# Made by make_jobs.py. Same lines as long.txt.\n" + L2 + L5)
