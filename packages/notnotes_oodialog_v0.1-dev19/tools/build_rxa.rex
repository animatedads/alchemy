/*----------------------------------------------------------------------------*/
/* Copyright (c) 2026 Tom Dyer, Rasen Falcon, Alchemy project.                */
/* Made available under the Common Public License v1.0.                       */
/* Architecture: Tom Dyer.  Coding: Claude (Fable 5.2); 0.1-dev2: Claude (Sonnet 5.6).                       */
/*----------------------------------------------------------------------------*/
/* build_rxa.rex: pack notNotes and its ooDialog front end as one .rxa.       */
/* usage: rexx tools/build_rxa.rex NOTNOTES_SRC RXA_TOOL OUT.rxa              */
/*   NOTNOTES_SRC  the src folder of alchemy_notnotes (holds AlchemyNotNotes.cls) */
/*   RXA_TOOL      tools/rxa.rex of oorexx_android                            */
/* The exit code is 0 when the archive is packed and passes the tool's check. */
parse arg notnotesSrc rxaTool out .
if out == "" then do
  say "usage: rexx tools/build_rxa.rex NOTNOTES_SRC RXA_TOOL OUT.rxa"
  return 2
end
parse source . . me
here = filespec("location", me)
stage = out || ".stage"
say "build_rxa: staging in" stage
call SysMkDir stage
call SysMkDir stage || "/RXA-INF"
/* oorexx_logging keeps its folders, so the stream target finds its core */
do library over .array~of("oorexx_logging_v0.7/src/LoggingCore.cls", "oorexx_logging_v0.7/src/MethodInterposition.cls", "oorexx_logging_stream_target_v0.1/src/LogStreamTarget.cls")
  folder = stage || "/" || library~left(library~pos("/") - 1)
  call SysMkDir folder
  call SysMkDir folder || "/src"
  copied = SysFileCopy(here || "../../" || library, stage || "/" || library)
  if copied \= 0 then do
    say "build_rxa: could not copy" library "(" || copied || ")"
    return 1
  end
  say "build_rxa: copied" library
end
files = .array~of(here || "../src/notNotes.rex", here || "../src/NotNotesDialogs.cls", here || "../src/NotNotesScreen.cls", here || "../src/NotNotesStudio.cls", here || "../src/NotNotesFrontEnd.cls", here || "../src/NotNotesDesign.cls", here || "../src/NotNotesRules.cls", here || "../src/NotNotesReading.cls", here || "../src/NotNotesJournal.cls", here || "../src/NotNotesTemplates.cls", here || "../src/NotNotesAsk.cls", here || "../src/NotNotesWorkbook.cls", here || "../src/NotNotesSignIn.cls", here || "../src/NotNotesLog.cls", here || "../src/NotNotesKeys.cls", here || "../src/NotNotesCopy.cls", here || "../src/NotNotesWire.cls", here || "../src/NotNotesRuleChart.cls", here || "../src/NotNotesChart.cls", here || "../src/NotNotesPicture.cls", here || "../src/NotNotesSiteTesting.cls", here || "../src/NotNotesSiteReport.cls", notnotesSrc || "/AlchemyNotNotes.cls")
do file over files
  target = stage || "/" || filespec("name", file)
  copied = SysFileCopy(file, target)
  if copied \= 0 then do
    say "build_rxa: could not copy" file "(" || copied || ")"
    return 1
  end
  say "build_rxa: copied" filespec("name", file)
end
/* the estate's packages, unchanged; their classes find each other by name    */
estate = .array~of("oorexx_rasenfalcon_auth_roles_v0.1-dev2/src/RasenFalconAuth.cls", "oorexx_ldap_identity_v0.1-dev9/src/IdentityDirectory.cls", "alchemy_objects_v0.8/src/AlchemySecurity.cls", "alchemy_objects_v0.8/src/AlchemyEvidence.cls", "oorexx_crypto_v0.8.6/src/crypto.cls")
estate~appendAll(.array~of("oorexx_business_rules_v0.1-dev13/business_rules.cls", "oorexx_business_rules_v0.1-dev13/feel_rules.cls", "oorexx_business_rules_v0.1-dev13/feel_expression.cls", "oorexx_business_rules_v0.1-dev13/rule_tests.cls", "oorexx_business_rules_v0.1-dev13/rule_editor_session.cls", "notnotes_mini_approval_app_v0.1-dev24/vendor/pdf/src/PdfCore.cls", "notnotes_mini_approval_app_v0.1-dev24/vendor/pdf/src/PdfDeflate.cls", "notnotes_mini_approval_app_v0.1-dev24/vendor/spreadsheet/SpreadsheetInterchange.cls", "notnotes_mini_approval_app_v0.1-dev24/vendor/spreadsheet/SpreadsheetModel.cls", "notnotes_mini_approval_app_v0.1-dev24/vendor/spreadsheet/SpreadsheetOpenFormats.cls", "notnotes_mini_approval_app_v0.1-dev24/vendor/spreadsheet/SpreadsheetRelations.cls", "oorexx_intention_service/src/IntentionService.cls", "oorexx_intention_service/src/IntentionContext.cls", "oorexx_intention_service/src/IntentionNLP.cls", "oorexx_intention_service/src/IntentionProviders.cls"))
estate~appendAll(.array~of("oorexx_intention_service/src/nlp/AnalogicalNLP.cls", "oorexx_intention_service/src/nlp/CalibratedNLP.cls", "oorexx_intention_service/src/nlp/ContrastiveNLP.cls", "oorexx_intention_service/src/nlp/DecisionListNLP.cls", "oorexx_intention_service/src/nlp/FiniteStateNLP.cls", "oorexx_intention_service/src/nlp/HyperdimensionalNLP.cls", "oorexx_intention_service/src/nlp/MetaNLP.cls", "oorexx_intention_service/src/nlp/PerceptronNLP.cls", "oorexx_intention_service/src/nlp/ProbabilisticNLP.cls", "oorexx_intention_service/src/nlp/RippleDownNLP.cls", "oorexx_intention_service/src/nlp/SymbolicNLP.cls"))
/* the flow chart control of the ooDialog Designer, unchanged                 */
do part over .array~of("Chart", "Diagrams", "Json", "Layout", "Mermaid", "Model", "Rexx", "Sources", "Sql", "View")
  estate~append("oorexx_oodialog_designer_v0.98/src/OodFlow" || part || ".cls")
end
call SysMkDir stage || "/nlp"
do library over estate
  name = filespec("name", library)
  if library~pos("/nlp/") > 0 then name = "nlp/" || name
  copied = SysFileCopy(here || "../../" || library, stage || "/" || name)
  if copied \= 0 then do
    say "build_rxa: could not copy" library "(" || copied || ")"
    return 1
  end
  say "build_rxa: copied" library
end
manifest = .stream~new(stage || "/RXA-INF/MANIFEST")
manifest~open("write replace")
manifest~lineOut("Rxa-Version: 1")
manifest~lineOut("Name: notNotes")
manifest~lineOut("Version: 0.1-dev19")
manifest~lineOut("Main: notNotes.rex")
manifest~lineOut("Needs: ooDialog")
manifest~lineOut("Description: notNotes: documents, forms, views, rules, approvals and replication")
manifest~lineOut("Author: Architecture Tom Dyer; coding Claude (Fable 5.2, Sonnet 5.6, Opus 5.6); notNotes core, authentication, rules, intentions, PDF and spreadsheets coding ChatGPT")
manifest~lineOut("Licence: CPL v1.0")
manifest~close
say "build_rxa: manifest written"
call SysFileDelete out
address system 'rexx "' || rxaTool || '" pack "' || stage || '" "' || out || '"'
if rc \= 0 then do
  say "build_rxa: pack failed, rc" rc
  return 1
end
address system 'rexx "' || rxaTool || '" check "' || out || '"'
if rc \= 0 then do
  say "build_rxa: the archive did not pass the check, rc" rc
  return 1
end
say "build_rxa: done," out
return 0
