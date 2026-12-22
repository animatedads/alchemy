/* test_rewrite.rex -- text in | text out. The same on both sides: it must be
 *  left alone. Several come from real sentences that an earlier version got
 *  wrong. Architecture: Tom Dyer. Code and cases: Claude (Opus 5.6). */
g = .TechEnglish~new; fails = 0; n = 0
do c over .array~of( -
 "The valve must be closed.|Close the valve.", "The filter must not be re-used.|Do not re-use the filter.", "The cover is to be removed carefully.|Remove the cover carefully.", "You must close the valve.|Close the valve.", "Please close the valve.|Close the valve.", -
 "It is necessary to close the valve.|Close the valve.", "If the light is on, the pump must be stopped.|If the light is on, stop the pump.", "The bolts must be tightened by the technician.|The technician must tighten the bolts.", "The arm will be moved by the robot.|The robot will move the arm.", -
 "Prior to removing the panel, open the switch.|Before you remove the panel, open the switch.", "After removal of the panel, clean the seal.|After you remove the panel, clean the seal.", "Perform an inspection of the pump.|Do an inspection of the pump.", "Carry out a visual inspection of the pump.|Do a visual inspection of the pump.", "Carry out the adjustment of the lever.|Adjust the lever.", -
 "The pump is driven by the motor.|The motor drives the pump.", "The doors were closed by the operator.|The operator closed the doors.", "Remove the cover and disconnect the plug.|Remove the cover. Disconnect the plug.", "Remove the cover, and then disconnect the plug.|Remove the cover. Disconnect the plug.", -
 "Open and close the valve.|Open and close the valve.", "Use the tool to lift the cover and hold the spring.|Use the tool to lift the cover and hold the spring.", "Hold the lever and turn the handle at the same time.|Hold the lever and turn the handle at the same time.", -
 "Don't open the valve; it's hot.|Do not open the valve. It is hot.", "Hold the ring and turn the nut.|Hold the ring and turn the nut.", "The permit has been obtained from the owner.|The permit has been obtained from the owner.", "Send the form so that we can determine if you qualify.|Send the form so that we can determine if you qualify.", "Do not use the Latin form (i.e.) in a title.|Do not use the Latin form (i.e.) in a title.", "The members are Ann, who sings; Bob, who plays; and Cal, who writes.|The members are Ann, who sings; Bob, who plays; and Cal, who writes.", "Do you stop the pump; do you close the valve?|Do you stop the pump; do you close the valve?", "Restore validates the list before changing the data.|Restore validates the list before changing the data.", "Tell us whether the rules help the owners while protecting the land.|Tell us whether the rules help the owners while protecting the land.", "Move the arm slowly and make sure that it does not touch the wall.|Move the arm slowly and make sure that it does not touch the wall.", "Stop the pump when the light comes on.|When the light comes on, stop the pump.", "Clean the filter if it is dirty.|Clean the filter if it is dirty.", "Oil the hinge only when the door is open.|Oil the hinge only when the door is open.", "Ensure the valve is closed.|Make sure that the valve is closed.", "Ensure correct operation.|Ensure correct operation.", "The colour is grey.|The color is gray.", "Go to the Design Centre.|Go to the Design Centre.", -
 "Use a cleaner, e.g. alcohol.|Use a cleaner, for example alcohol.", "He utilized the tool.|He used the tool.", "The tank contains approximately 20 litres of oil.|The tank contains approximately 20 liters of oil.", -
 "The program checks the file before running it.|The program checks the file before running it.", "The criteria do not need to be complicated.|The criteria do not need to be complicated.", "Regulations do not have to be written well.|Regulations do not have to be written well.", -
 "It must be established that the pump is off.|It must be established that the pump is off.", "Plans must be written here and contain a map.|Plans must be written here and contain a map.", "Staff may require you to sign.|Staff may require you to sign.", "All drugs are required to have a label.|All drugs are required to have a label.", -
 "Parts that are damaged, altered, or modified are scrap.|Parts that are damaged, altered, or modified are scrap.", "Two units (one runs; one waits) are there.|Two units (one runs; one waits) are there.", "Pin dev34; dev33 is old.|Pin dev34. dev33 is old.", -
 "WARNING: The cover must be removed.|WARNING: The cover must be removed.", "`utilize x`|`utilize x`", "# Utilize this|# Utilize this", "| utilize | x ||| utilize | x |", "Close the valve.|Close the valve.")
 if c~left(1) == "|" then do; in = "| utilize | x |"; want = in; end
 else parse var c in "|" want
 r = g~work(in); n = n + 1
 if r["text"] \== want then do; fails = fails + 1; say "FAIL" in "=> [" || r["text"] || "] want [" || want || "]"; end
 /* a second pass changes nothing */
 if g~work(r["text"])["text"] \== r["text"] then do; fails = fails + 1; say "FAIL a second pass changes" r["text"]; end
end
/* what is found, and only suggested in a warning */
r = g~work("WARNING: The cover must be removed.")
n = n + 1; if r["edits"]~items \= 1 | r["edits"][1]["applied"] | r["edits"][1]["after"]~pos("Remove the cover") = 0 then do; fails = fails + 1; say "FAIL a warning must come back with a suggestion that is not applied"; end
do c over .array~of("5.1|Put the first bolt, the second bolt, the third bolt, the washer, the nut, the spring, the pin and the small clip in the box.", "2.1|The fuel control unit pressure sensor is hot.", "3.2|The pump has stopped.", "3.2|The pump is running.", "3.6|The panel was removed.", "3.5|Clean it by turning the handle.", "4.5|Remove cover.", "GR-3|Tell him now.", "5.5|NOTE: Close the valve.", "7.2|CAUTION: Acid is in the tank.", "7.3|WARNING: Do not touch the pipe.", "5.5|NOTE: The level must be 5 mm.", "2.1|The small hydraulic pump motor is hot.", "5.1|WARNING: The steam in the red pipe is so hot that a person who touches the pipe for one moment only will have bad burns.", "6.3|The steam that goes through the red pipe is so hot that a person who touches the pipe for one moment only will have very bad burns on the hand.", "6.6|One is on. Two is on. It is on. It is off. It is hot. It is cold. It is wet.")
 parse var c rule "|" text; r = g~work(text); hit = .false; n = n + 1
 do f over r["findings"]; if f["rule"] == rule then hit = .true; end
 if \hit then do; fails = fails + 1; say "FAIL" rule "was not found in" text; end
end
do t over .array~of("Remove the cover.", "The valve is closed.", "Make sure that the switch is off.", "The pump supplies oil to the engine.", "If the light is on, stop the engine.", "Do not touch the hot parts.", "Put 20 kg of sand in the box (refer to the table on the last page of this manual for the correct type of sand).")
 r = g~work(t); n = n + 1
 if r["findings"]~items + r["edits"]~items + r["clarify"]~items > 0 then do; fails = fails + 1; say "FAIL something is found in good text:" t; end
end
/* questions, and the writer's answers */
do c over .array~of("The seal should be cleaned.|should|must|Clean the seal.", "You should clean the seal.|should|recommended|We recommend that you clean the seal.", "Check the oil level.|check|measure|Measure the oil level.", "Check the brake.|check|do_check|Do a check of the brake.", "Turn the screw as required.|as required|until it stops|Turn the screw until it stops.", "The pump may stop.|may|can|The pump can stop.", "Close valve A and/or valve B.|and/or|or|Close valve A or valve B.")
 parse var c text "|" term "|" key "|" want
 r = g~work(text); n = n + 1
 if r["hang_on"] \== "CLARIFY" | r["clarify"][1]["term"] \== term then do; fails = fails + 1; say "FAIL" term "was not asked in" text; end
 a = .directory~new; a[term] = key; r = g~work(text, a)
 if r["text"] \== want | r["hang_on"] \== "" then do; fails = fails + 1; say "FAIL" term key "gives [" || r["text"] || "] want [" || want || "]" r["hang_on"]; end
end
do t over .array~of("Submit it in May.", "If the seal is damaged, replace it.", "Make sure that the service door is closed.")
 n = n + 1; if g~work(t)["clarify"]~items > 0 then do; fails = fails + 1; say "FAIL a needless question in" t; end
end
if fails = 0 then say "PASS test_rewrite:" n "cases"; else say "FAIL test_rewrite:" fails "of" n
exit (fails > 0)
::requires "TechEnglish.cls"
