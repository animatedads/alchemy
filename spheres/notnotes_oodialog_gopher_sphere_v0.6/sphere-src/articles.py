# Architecture: Tom Dyer. Coding: Claude (Fable 5.2). Written by: Claude (Fable 5.2); 0.3 and 0.4: Claude (Sonnet 5.6); 0.5 and 0.6: Claude (Opus 5.6).
# The articles of the notnotes-oodialog sphere. Run: python3 articles.py PACKAGE_DIR OUTDIR
import json, sys, pathlib, hashlib
V = "0.6"
PKG = "notnotes_oodialog_v0.1-dev6"
ROOT = pathlib.Path(sys.argv[1])
def sha(member): return hashlib.sha256((ROOT / member).read_bytes()).hexdigest()
def art(id, title, summary, invariants, procedure, prov):
    return {"kind": "article", "id": id, "version": V, "sphere": "notnotes-oodialog", "title": title,
            "summary": summary, "authority": "project-artifact", "invariants": invariants,
            "procedure": procedure,
            "provenance": [{"artifact": PKG, "sha256": sha(m), "member": m, "claim": c} for m, c in prov]}
A = []
A.append(art("notnotes-oodialog.start", "Start here: notNotes, a notes application on the estate's parts, for a phone and a desktop",
 "0.1-dev6 (31 Dec 2026). People make forms, views and rules, fill in documents, approve them and replicate them between two nodes. One ooRexx program with ooDialog screens, packed as notNotes.rxa. Tom Dyer asked for a test application for ooRexx on Android, then for a competent application that allows document definitions and rules and shows the estate's features. Layers, each knowing only those before it: NotNotesRules (joins documents to oorexx_business_rules), NotNotesDesign (an application as data: forms, views, rules; its text is JSON), NotNotesJournal, NotNotesFrontEnd (NotNotesWorkspace: nodes, files, edits, approvals, export; no screen in it), NotNotesTemplates (the three applications and the shelf), NotNotesSignIn (people, passwords, the protected methods, NotNotesDesk), NotNotesAsk (the Intention Service), then the screens: NotNotesScreen, NotNotesStudio, NotNotesDialogs. dev1 to dev5 have Autobuild PASS; for dev6 see its receipt. Tom ran dev1 on his phone; nothing later has been run on one.",
 ["The estate's packages are used unchanged; a need is a request to their lane, or a subclass here (NotNotesWorkbook).",
  "ooRexx refuses circular ::requires: keep the order of the layers.",
  "A screen talks to NotNotesDesk and holds no workspace, document, role or token.",
  "An edit is looked at whole (NotNotesWorkspace~prepare) before a document is touched: node~document answers the stored object itself.",
  "The program is plain ooDialog: nothing of Android, the page or Qt in it."],
 ["Build: rexx tools/build_rxa.rex NOTNOTES_SRC RXA_TOOL notNotes.rxa.", "What comes next: PLAN.md in this sphere's folder."],
 [("README.md", "What it does, what it stands on, limits."), ("src/NotNotesFrontEnd.cls", "The workspace."), ("src/NotNotesDesign.cls", "The design."), ("src/notNotes.rex", "The program."), ("notNotes.rxa", "The archive.")]))
A.append(art("notnotes-oodialog.guide", "User guide: from the first start to an application of your own",
 "FIRST START. Give your sign-in name, your name and a password. Tick the box to add three people for a demonstration. CHOOSE an application, or a new one. SIGN IN. THE WINDOW. Node is the copy you look at. View is the list. Type in Ask: rows that hold what you type are shown; press Go to ask for something in words. New, Open, Replicate and More do the rest. A DOCUMENT. A star marks what must be filled in. A grey box is worked out by a rule or was fixed when the link was made. Save tells you which rule says no. More shows its journal, what the rules say, prints it, or asks somebody to approve it. APPROVE. A document that needs it is in Waiting for approval; one you were asked to decide is in Referred to me. A change after an approval makes it wait again. DESIGN (More). Add a form, a view or a rule; nothing changes until Use this design. In a rule, the list shows what may come next, and Try it runs it on a document. PEOPLE (More). Add somebody, choose what they may do, suspend them, give a new password. JOURNAL. Who did what; Is it unchanged looks at every line.",
 ["Ask wants a yes before a document is changed.", "Neither copy of a document in conflict is overwritten.", "Files written are in the folder out, in the data folder."],
 ["To show it: Purchase Requests; as FIELD ask 'requests over 1000', then 'refer build server to manager'; sign in as MANAGER, Referred to me, Open, What the rules say, Approve; Journal."],
 [("README.md", "How to run it."), ("evidence/07-desktop.png", "The desktop layout."), ("evidence/01-set-up.png", "The first start.")]))
A.append(art("notnotes-oodialog.rules", "Rules in notNotes: the names a rule may use, the three kinds, and the traps",
 "Rules are FEEL/1.5-profile2 of oorexx_business_rules 0.1-dev13, whose paths are numbers only. NotNotesRuleBook~namesFor gives every form its names: Field for a number, a computed field, a date (days) or a yes-or-no (1 or 0); Field.Choice_words, 1 when that choice is made; Field.given, 1 when it is filled in; Reference.Field for the document pointed at; today. NotNotesFacts answers them, a method for each. Kinds: COMPUTE fills a computed field (before the checks), CHECK refuses the save with its message, APPROVAL makes the document wait. A check that needs an empty field is passed over; an approval that does is asked for. A condition a person asks for (Amount > 1000) is a rule too, tried with NotNotesRuleBook~try.",
 ["No rule is evaluated here: the engine decides.", "A field cannot have a name that a document already answers (Supplier, Items, Revision): badFieldName refuses it, because views send the name as a message.", "Text cannot be compared: the profile has no text paths."],
 ["A new kind of field: TYPES in NotNotesFieldDesign, namesFor and NotNotesFacts~answer, prepare in the workspace, and the field and document dialogs."],
 [("src/NotNotesRules.cls", "All of it."), ("tests/t06_design.rex", "51 checks.")]))
A.append(art("notnotes-oodialog.ask", "The Ask line: how plain words reach a guarded action through the Intention Service",
 "NotNotesWordReader is a provider (propose) that reads the words with the application's own forms, fields, choices, people and documents, fetched anew each time. oorexx_intention_service settles the rest: the bucket LOOK runs at once, the bucket WRITE wants every slot and a yes. Slot resolvers (NOTNOTES_DOCUMENT, NOTNOTES_PERSON) turn an answer into an id. When an intention is ready NotNotesAsk~act does it through NotNotesDesk, so words give nobody more than the buttons do. AlchemyNotNotesIntentions.cls (core) was read and not used: its events save straight to the node, past the guard, the rules and the journal, and its interrogator turns values into capitals.",
 ["Understanding is not permission: the guard and the rules still decide.", "Replicate and print are in LOOK and run without a yes."],
 ["A new thing to ask for: a register line, a branch in propose, a branch in act, and checks in t10_ask."],
 [("src/NotNotesAsk.cls", "All of it."), ("tests/t10_ask.rex", "29 checks.")]))
A.append(art("notnotes-oodialog.sign-in", "Sign-in and roles since 0.1-dev5: which estate classes, and what they do not protect",
 "0.1-dev1 to dev4 had no authentication; Tom Dyer pointed it out on 31 Dec 2026. The deciding is done by the estate's classes, unchanged: IdentityDirectory (people, groups), RFAuthentication (sessions), RFDirectoryRoles (roles from groups), RFMethodRegistry and RFApplication (each call judged by the interpreter's Security Manager). NotNotesSignIn.cls adds the password check (NotNotesPasswordBook), the protected methods (NotNotesService: viewRows, openDocument, compareDocument for READER; saveDocument, replicateNode and more for EDITOR; decide for APPROVER; the design for DESIGNER; people for ADMIN) and what a screen talks to (NotNotesDesk). RFApplication passes texts only, so NotNotesPack carries several texts as one, exactly. An approval is notNotes' own referral decision (refer, setCurrentUser, decideReferral), so the name replicates with the document. In pure ooRexx a guarded call takes about 30 ms on native Linux and one SHA-256 about 25 ms.",
 ["A screen holds a NotNotesDesk and nothing behind it: no workspace, document, role or token.",
  "Leaving a button out is a courtesy; the guard refuses.",
  "A caller cannot say who it is: saveDocument, decide and replicateNode ask RFAuthentication whose session it is.",
  "It keeps honest people in their roles on one device. Who can read the app's files can read the documents and replace the passwords file.",
  "An approval is a name, not a signature."],
 ["Another password check (LDAP bind, Secret Broker): give NotNotesDesk an object with bind(name, password) that answers ok and principalId (REQ-00018165 asks which one a phone should use).",
  "People are in notNotes.people (NotNotesPeople); every desk follows its changes at the next call.",
  "A new thing a screen may do: a protected method on NotNotesService, a route with its roles in NotNotesDesk, and checks in t04_signin."],
 [("src/NotNotesSignIn.cls", "All of it."), ("tests/t04_signin.rex", "44 checks."), ("tests/t05_signin.steps", "On the screen."), ("evidence/11-journal.png", "The journal of an approval.")]))
A.append(art("notnotes-oodialog.testing", "How it is tested, the results of 0.1-dev6, and the traps met",
 "tests/run_tests.rex takes everything from the shipped notNotes.rxa. Without a screen: t01_model 61, t04_signin 44, t06_design 51, t07_desk 24, t10_ask 29 checks, passed on native Linux ooRexx 5.4.0 and ooRexx/WASM 5.3.0. On ooDialog/WASM in Chromium: t02_ui, t03_sites, t05_signin, t08_studio at 412 by 800, t09_wide at 1280 by 860, passed. Autobuild runs the first five natively. Not tested: a phone, native views, Qt6, Java, Windows.",
 ["The page's runner stops a test after 30 seconds: split it, or use fewer password rounds (NotNotesPasswordBook~new(file, 2)).",
  "Never name a dialog's method show, move or edit's like: they are ooDialog's own (a dialog whose show was overridden stayed hidden).",
  "Wait for something the new screen alone has (a column's heading), not for a text the old one had too.",
  "list-view events: SELECTCHANGED; combo and list boxes: SELCHANGE.",
  "raise syntax 93.900 adds a full stop to its message: take the sentence from the condition's additional.",
  "call void cannot take a message with arguments: write the message as an instruction."],
 ["rexx tests/run_tests.rex : without a screen.", "rexx tests/run_tests.rex OODIALOG_WASM_DIR : everything.", "rexx tests/run_tests.rex OODIALOG_WASM_DIR t09_wide : one screen test."],
 [("tests/run_tests.rex", "The runner."), ("tests/t08_studio.steps", "An application made on the phone."), ("tests/t09_wide.steps", "The desktop.")]))
A.append(art("notnotes-oodialog.other-apps", "The other notNotes applications on main, and which one this front end should show next",
 "Looked at on 31 Dec 2026 by reading, except where said. The two applications here (Service Sales Tracker, Site Visits) are small demos on the core class. The larger ones are ChatGPT's. notnotes_mini_approval_app_v0.1-dev24, Mini NotNotes: the application the others stand on; user-made document formats, reports, sub-views, many-document references, dates through the Time Service, submit, approve and reject, SQLite or file store. It has a presentation contract meant for any renderer: semanticApplicationProjection, semanticCollectionRange (at most 100 rows), semanticDocumentProjection. initech_notnotes_helpdesk_v0.1-dev5 (examples): a help desk over it, whose person is a command-line name that nobody checks. notnotes_estate_service_v0.1-dev15: Mini NotNotes behind RFAuthentication, ApplicationAuthorization, SecurityManager and UK zoning, list and read only; no approval, because Mini NotNotes decides everything as one fixed reviewer, codex. notnotes_wire_web, notnotes_windows_client, notnotes_designer_browser and the Swing client are other screens. Tried here: Mini NotNotes with MININOTES_DB_BACKEND=file opens, seeds its five documents and answers its projection on native Linux ooRexx 5.4.0 in 0.3 s with no native library (its classes are 1.4 MB). That was proposed as 0.1-dev6 and set aside the same evening, when Tom Dyer asked for a competent application of its own: Mini NotNotes has one node, no replication and one fixed reviewer. Its PDF and spreadsheet classes are used here.",
 ["The fixed reviewer codex is Mini NotNotes' own known blocker (sphere notnotes, article notnotes.security): do not show its approvals as a person's until the signed-in person is the node's current user.",
  "Mini NotNotes is not changed from this lane; a need is a request to lane notnotes-core.",
  "Another chat's design says a NotNotes desktop screen should be made with the ooDialog Designer (sphere notnotes, article notnotes.ui): weigh that before writing new forms by hand."],
 ["Read the sphere notnotes, articles notnotes.ui, notnotes.security and notnotes.estate-service.",
  "First check: MiniNotesApp~node~setCurrentUser with the signed-in person, then decideSelected; its private reviewer may still be used (MiniNotesApp.cls, decideSelected)."],
 [("README.md", "This front end's side.")]))
A.append(art("notnotes-oodialog.next-work", "What comes next, to Monday 4 January 2027",
 "PLAN.md in this sphere's folder (spheres/notnotes_oodialog_gopher_sphere_v0.6/PLAN.md on main). In order: the desktop on a real renderer (Java, Qt6), replication between two programs, a rule shown as a flow chart with the ooDialog Designer's control, a form laid out in the Designer, and what a showing needs. HANDOVER.md is the handover of 31 Dec 2026; its ten rules still hold, its three days of work are done.",
 ["Tom Dyer's word, or a report from his phone, comes before the plan.", "A published version folder is never changed; git history is never rewritten."],
 ["Read PLAN.md, then the rules in HANDOVER.md."], [("README.md", "The limits the plan starts from.")]))
out = pathlib.Path(sys.argv[2]); out.mkdir(parents=True, exist_ok=True)
for a in A:
    (out / (a["id"] + ".json")).write_text(json.dumps(a, indent=1, ensure_ascii=False) + "\n")
print(len(A), "articles")
