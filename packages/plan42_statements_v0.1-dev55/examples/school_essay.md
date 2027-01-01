# A 1200 pupil high school timetable

This is a much harder shape than a candle shop. A shop mostly says what a thing is and what may happen to it next. A timetable is mostly relationships: this teacher, with this group, in this room, at this time, for this subject, and none of those may be in two places at once. The language is good at the first kind of rule and, as the cannot say list at the end admits, weak at the second. So I have built the strongest honest version I can, and named the gaps rather than pretending they are covered.

The central decision: I split lessons by the room they need. A general lesson, a lab lesson, a gym lesson and a science exam are separate kinds of thing, because the language can say that a new gym lesson needs a room whose kind is sportshall, but it cannot say if the subject is gym then the room must be a sportshall. Splitting by need is how chemistry gets lab time, gym never lands in a classroom, and biology exams happen in science labs instead of maths rooms. The price is four lists instead of one timetable, and that price is real.

I chose a five day week with six periods a day, which is common enough, and limits sized for 1200 pupils: groups up to 36, rooms up to 300 for a hall, teachers teaching at most 30 periods a week. The school should be asked about its actual day, its period length, whether it runs a one week or two week timetable, and whether groups are form groups, sets, or both, because sets by subject would change the design below. I chose one kind of pupil group, called a cohort, to keep it readable.

## Subjects

A subject knows its department, what sort of room it needs, how many periods a week it should have, and how many of those should be in a lab. It counts periods scheduled and lab periods done, so a subject short of lab time can be marked. The marking threshold is fixed, because the language cannot compare the count against each subject's own lab need, and that is in the cannot say list.

- Make me a class subject in the package school.
- A subject has a name, a department, a room need, a periods needed, a lab periods needed, a scheduled and a labs done.
- The name is text from 1 to 40 letters.
- The department is one of science, maths, english, humanities, languages, arts, technology and sport.
- The room need is one of classroom, lab, sportshall, workshop, studio and hall.
- The periods needed is a number from 0 to 30 with 0 decimal places.
- The lab periods needed is a number from 0 to 30 with 0 decimal places.
- The scheduled is a number from 0 to 999 with 0 decimal places.
- The labs done is a number from 0 to 999 with 0 decimal places.
- A new subject starts with a scheduled of 0.
- A new subject starts with a labs done of 0.
- I can cover a subject. The scheduled goes up by 1. Call it cover.
- I can do lab work in a subject. The labs done goes up by 1. Call it labdone.
- I keep a list of subjects.
- I can add a subject to the list.
- I can change a subject in the list.
- I can close a subject in the list.
- The screen does not show a closed subject.
- The list is kept.
- The list is in the order of the name.
- The title of the screen is Subjects.
- The screen shows the list of subjects.
- I can find a subject by the name.
- I can show the subjects where the department is science.
- I can show the subjects where the room need is lab.
- A subject is marked on the screen when the labs done is under 1.

## Teachers

A teacher has a department, a maximum load, a count of periods taught, and a standing, so someone on leave or who has left cannot be given new lessons. The count stops at 30 for everyone, because the language cannot stop each teacher at their own maximum, and a part timer's maximum is therefore only advice on the screen. Teachers log on with their email and see only their own lessons, of all four kinds.

- Make me a class teacher in the package school.
- A teacher has a full name, an email, a department, a maximum periods, a taught and a standing.
- The full name is text from 1 to 60 letters.
- The email is text from 3 to 100 letters.
- The department is one of science, maths, english, humanities, languages, arts, technology and sport.
- The maximum periods is a number from 0 to 30 with 0 decimal places.
- The taught is a number from 0 to 30 with 0 decimal places.
- The standing is one of available, leave and left.
- A new teacher starts with a taught of 0.
- A new teacher starts with a standing of available.
- I can teach with a teacher. The taught goes up by 1. Call it teach.
- The taught must not go over 30.
- I can send on leave a teacher. The standing becomes leave. Call it grantleave.
- I can bring back a teacher. The standing becomes available. Call it return.
- I keep a list of teachers.
- I can add a teacher to the list.
- I can change a teacher in the list.
- I can close a teacher in the list.
- The screen does not show a closed teacher.
- The list is kept.
- The list is in the order of the full name.
- The title of the screen is Teachers.
- The screen shows the list of teachers.
- I can find a teacher by the full name.
- I can show the teachers where the department is science.
- I can show the teachers where the standing is available.
- A teacher is marked on the screen when the taught is over 24.

## Rooms

A room has a kind and a capacity, and counts how many periods it is booked for, so an overused lab or an idle classroom shows up. Kind is what the lesson rules check. Capacity can only be checked against a fixed number, not against the size of the group coming in, so I used fixed floors for lab, gym and exam lessons and put the real comparison in the cannot say list.

- Make me a class room in the package school.
- A room has a name, a kind, a capacity and a booked.
- The name is text from 1 to 40 letters.
- The kind is one of classroom, lab, sportshall, workshop, studio and hall.
- The capacity is a number from 1 to 300 with 0 decimal places.
- The booked is a number from 0 to 30 with 0 decimal places.
- A new room starts with a booked of 0.
- I can book a room. The booked goes up by 1. Call it book.
- The booked must not go over 30.
- I keep a list of rooms.
- I can add a room to the list.
- I can change a room in the list.
- I can close a room in the list.
- The screen does not show a closed room.
- The list is kept.
- The list is in the order of the name.
- The title of the screen is Rooms.
- The screen shows the list of rooms.
- I can find a room by the name.
- I can show the rooms where the kind is lab.
- I can show the rooms where the kind is sportshall.
- I can show the rooms where the kind is classroom.
- A room is marked on the screen when the booked is over 27.

## Pupil groups

A cohort is a group of pupils who are timetabled together, with a year and a size. It counts periods scheduled, and 30 is a full week on my chosen day, so a group over 27 is marked as nearly full and a group cannot be given a thirty first period. With 1200 pupils and groups around 30, the school has roughly forty cohorts, which the limits allow.

- Make me a class cohort in the package school.
- A cohort has a name, a year, a size and a scheduled.
- The name is text from 1 to 20 letters.
- The year is a number from 7 to 13 with 0 decimal places.
- The size is a number from 1 to 36 with 0 decimal places.
- The scheduled is a number from 0 to 30 with 0 decimal places.
- A new cohort starts with a scheduled of 0.
- I can attend with a cohort. The scheduled goes up by 1. Call it attend.
- The scheduled must not go over 30.
- I keep a list of cohorts.
- I can add a cohort to the list.
- I can change a cohort in the list.
- I can close a cohort in the list.
- The screen does not show a closed cohort.
- The list is kept.
- The list is in the order of the name.
- The title of the screen is Pupil groups.
- The screen shows the list of cohorts.
- I can find a cohort by the name.
- A cohort is marked on the screen when the scheduled is over 27.

## Timeslots

A timeslot is one period on one day. Making slots things in their own right is what lets a lesson belong to a time, and lets the screen say how many lessons a slot holds, which is the nearest the language gets to seeing a clash. It cannot refuse the clash itself, because nothing says two lessons may not share a teacher and a slot. That is the single biggest gap in this essay and it heads the cannot say list.

- Make me a class timeslot in the package school.
- A timeslot has a label, a day and a period.
- The label is text from 1 to 20 letters.
- The day is one of monday, tuesday, wednesday, thursday and friday.
- The period is a number from 1 to 6 with 0 decimal places.
- I keep a list of timeslots.
- I can add a timeslot to the list.
- I can change a timeslot in the list.
- The list is kept.
- The list is in the order of the label.
- The title of the screen is Timeslots.
- The screen shows the list of timeslots.
- I can show the timeslots where the day is monday.
- I can show the timeslots where the day is friday.

## General lessons

A general lesson belongs to a subject, a teacher, a room, a cohort and a timeslot. The teacher must be available and the room must be a classroom, so general lessons do not quietly eat the labs. Adding one counts against the teacher, the room, the cohort and the subject, and if any of those counts is refused, for instance a teacher already at 30, nothing is added. Lessons are closed rather than removed, so last term's timetable stays for the history.

- Make me a class lesson in the package school.
- A lesson has a note.
- The note is text from 0 to 100 letters.
- I keep a list of lessons.
- I can add a lesson to the list.
- I can change a lesson in the list.
- I can close a lesson in the list.
- The screen does not show a closed lesson.
- The list is kept.
- The oldest lesson comes first.
- A lesson belongs to a subject.
- A lesson belongs to a teacher.
- A lesson belongs to a room.
- A lesson belongs to a cohort.
- A lesson belongs to a timeslot.
- In a new lesson the standing of the teacher must be available.
- In a new lesson the kind of the room must be classroom.
- When I add a lesson I teach the teacher.
- When I add a lesson I book the room.
- When I add a lesson I attend the cohort.
- When I add a lesson I cover the subject.
- The screen shows how many lessons a teacher has.
- The screen shows how many lessons a room has.
- The screen shows how many lessons a cohort has.
- The screen shows how many lessons a timeslot has.
- The title of the screen is Lessons.
- The screen shows the list of lessons.

## Lab lessons

A lab lesson is the same shape, but the room must be a lab, the subject must need a lab, and the room must hold at least 24, so a cupboard with a sink does not count as chemistry space. Adding one also counts a lab period done for the subject, which is how all chemistry classes having no lab time becomes visible. It does not guarantee each cohort its share of lab time, only the subject as a whole, and that is in the cannot say list.

- Make me a class lablession in the package school.
- A lablession has a note.
- The note is text from 0 to 100 letters.
- I keep a list of lablessions.
- I can add a lablession to the list.
- I can change a lablession in the list.
- I can close a lablession in the list.
- The screen does not show a closed lablession.
- The list is kept.
- The oldest lablession comes first.
- A lablession belongs to a subject.
- A lablession belongs to a teacher.
- A lablession belongs to a room.
- A lablession belongs to a cohort.
- A lablession belongs to a timeslot.
- In a new lablession the standing of the teacher must be available.
- In a new lablession the kind of the room must be lab.
- In a new lablession the capacity of the room must not be under 24.
- In a new lablession the room need of the subject must be lab.
- When I add a lablession I teach the teacher.
- When I add a lablession I book the room.
- When I add a lablession I attend the cohort.
- When I add a lablession I cover the subject.
- When I add a lablession I labdone the subject.
- The screen shows how many lablessions a teacher has.
- The screen shows how many lablessions a room has.
- The screen shows how many lablessions a cohort has.
- The screen shows how many lablessions a subject has.
- The title of the screen is Lab lessons.
- The screen shows the list of lablessions.

## Gym lessons

A gym lesson must be in a sportshall holding at least 30, taught by an available teacher, for a subject that needs a sportshall. That is the direct answer to not having gym in a room which will not take gym. Outdoor games on a field cannot be said, because the rule can name one kind of room and not two, so the field is in the cannot say list.

- Make me a class gymlesson in the package school.
- A gymlesson has a note.
- The note is text from 0 to 100 letters.
- I keep a list of gymlessons.
- I can add a gymlesson to the list.
- I can change a gymlesson in the list.
- I can close a gymlesson in the list.
- The screen does not show a closed gymlesson.
- The list is kept.
- The oldest gymlesson comes first.
- A gymlesson belongs to a subject.
- A gymlesson belongs to a teacher.
- A gymlesson belongs to a room.
- A gymlesson belongs to a cohort.
- A gymlesson belongs to a timeslot.
- In a new gymlesson the standing of the teacher must be available.
- In a new gymlesson the kind of the room must be sportshall.
- In a new gymlesson the capacity of the room must not be under 30.
- In a new gymlesson the room need of the subject must be sportshall.
- When I add a gymlesson I teach the teacher.
- When I add a gymlesson I book the room.
- When I add a gymlesson I attend the cohort.
- When I add a gymlesson I cover the subject.
- The screen shows how many gymlessons a teacher has.
- The screen shows how many gymlessons a room has.
- The screen shows how many gymlessons a cohort has.
- The title of the screen is Gym lessons.
- The screen shows the list of gymlessons.

## Science exams

A science exam must be in a lab, for a science subject that needs a lab, with room for at least 24. That is the direct answer to biology exams occurring in maths department rooms when the school has perfectly good science labs. I did not make a general exam kind, because an exam that may be in a hall or a classroom cannot name both, and a science exam was the case raised. Exams remember when they were added and are due 14 days later, as a nudge to have invigilation and papers sorted, unless they are done. I chose 14 days; the school should be asked.

- Make me a class scienceexam in the package school.
- A scienceexam has a note and a progress.
- The note is text from 0 to 100 letters.
- The progress is one of planned and done.
- A new scienceexam starts with a progress of planned.
- I can finish a scienceexam. The progress becomes done. Call it finish.
- In a finish the progress must be planned.
- I keep a list of scienceexams.
- I can add a scienceexam to the list.
- I can change a scienceexam in the list.
- I can close a scienceexam in the list.
- The screen does not show a closed scienceexam.
- The list is kept.
- The oldest scienceexam comes first.
- A scienceexam remembers the day and the time it was added.
- A scienceexam belongs to a subject.
- A scienceexam belongs to a teacher.
- A scienceexam belongs to a room.
- A scienceexam belongs to a cohort.
- A scienceexam belongs to a timeslot.
- In a new scienceexam the standing of the teacher must be available.
- In a new scienceexam the kind of the room must be lab.
- In a new scienceexam the capacity of the room must not be under 24.
- In a new scienceexam the department of the subject must be science.
- In a new scienceexam the room need of the subject must be lab.
- When I add a scienceexam I book the room.
- A scienceexam is due 14 days after it was added.
- A scienceexam is marked on the screen when it is overdue.
- The screen shows the day a scienceexam is due.
- A scienceexam is not overdue when the progress is done.
- When a scienceexam is overdue I tell the outside exams officer.
- The screen shows how many scienceexams a room has.
- The screen shows how many scienceexams a cohort has.
- The title of the screen is Science exams.
- The screen shows the list of scienceexams.
- I can show the scienceexams where the progress is planned.

## Who may do what

Only the timetabler builds the timetable. I used that role name, and headteacher alongside for subjects, teachers, rooms and cohorts, since those change rarely and matter. Teachers log on and see only their own lessons of every kind, so a teacher's page is their week and nobody else's. Pupils and parents are not in this version; the school should be asked whether they should see a cohort timetable, and if so whether that is public or behind a log on.

- The app needs a log on.
- The accounts are kept in the database.
- A teacher logs on with the email.
- Only the timetabler can manage a lesson.
- Only the timetabler can manage a lablession.
- Only the timetabler can manage a gymlesson.
- Only the timetabler can manage a scienceexam.
- Only the timetabler and the headteacher can manage a subject.
- Only the timetabler and the headteacher can manage a teacher.
- Only the timetabler and the headteacher can manage a room.
- Only the timetabler and the headteacher can manage a cohort.
- Only the timetabler and the headteacher can manage a timeslot.
- A teacher sees only the lessons of the teacher.
- A teacher sees only the lablessions of the teacher.
- A teacher sees only the gymlessons of the teacher.
- A teacher sees only the scienceexams of the teacher.

## What I cannot say

These are the usual things a school must consider that this language cannot say, however the things are split. The first three are the heart of timetabling, and without them this is a well kept set of lists with good room rules, not yet a timetable that can be trusted. The rest are the daily realities around the edges.

- I cannot say: a teacher cannot have two lessons in the same timeslot.
- I cannot say: a room cannot have two lessons in the same timeslot.
- I cannot say: a cohort cannot have two lessons in the same timeslot.
- I cannot say: the capacity of the room must be at least the size of the cohort.
- I cannot say: the department of the teacher must match the department of the subject.
- I cannot say: a teacher stops at their own maximum periods rather than at 30.
- I cannot say: a part time teacher is only available on some days.
- I cannot say: each cohort gets its share of lab periods for chemistry rather than the subject as a whole.
- I cannot say: a subject is spread across the week rather than bunched on one day.
- I cannot say: some lessons are double periods and must sit side by side.
- I cannot say: nobody has more than a set number of lessons in a row without a break.
- I cannot say: lunch and break fall at the same time for everyone or are staggered by year.
- I cannot say: a gym lesson may be in a sportshall or on a field.
- I cannot say: an exam may be in a hall or a classroom but not a lab unless it is science.
- I cannot say: a workshop subject needs a workshop and a studio subject needs a studio without more kinds of lesson.
- I cannot say: sets split a cohort by subject so different pupils go to different teachers at the same time.
- I cannot say: a teacher needs a free period for planning and marking in a particular part of the week.
- I cannot say: cover is arranged when a teacher is absent on the day.
- I cannot say: the timetable is worked out for you rather than entered lesson by lesson.
# Additions to the school timetable

These sections sit on top of the timetable essay. Two earlier sections change: teachers gain a gym clearance, and gym lessons for older girls become their own kind, for the safeguarding reason below. Everything else is new kinds of thing added after cohorts and timeslots. Where the language still cannot carry a rule, especially anything about the actual time of day, the wifi itself, or counting across a whole day, I have said so at the end rather than faking it.

## Sets by subject

Some pupils are good at maths, some at english, and hardly any at computing, so one cohort for everything will not do. I split sets by subject, the same trick as lab and gym lessons, because the language cannot say a pupil's maths set must be a maths set if sets are one kind. Each set has a level. I chose foundation, core and advanced. Computing sets will mostly be foundation, and an advanced computing set is marked, not because it is wrong, but because it will be small and probably needs protecting in the timetable. The school should be asked how many levels it really runs in each subject.

- Make me a class mathsset in the package school.
- A mathsset has a name and a level.
- The name is text from 1 to 20 letters.
- The level is one of foundation, core and advanced.
- I keep a list of mathssets.
- I can add a mathsset to the list.
- I can change a mathsset in the list.
- The list is kept.
- The list is in the order of the name.
- The title of the screen is Maths sets.
- The screen shows the list of mathssets.
- I can show the mathssets where the level is advanced.
- Make me a class englishset in the package school.
- An englishset has a name and a level.
- The name is text from 1 to 20 letters.
- The level is one of foundation, core and advanced.
- I keep a list of englishsets.
- I can add an englishset to the list.
- I can change an englishset in the list.
- The list is kept.
- The list is in the order of the name.
- The title of the screen is English sets.
- The screen shows the list of englishsets.
- I can show the englishsets where the level is advanced.
- Make me a class computingset in the package school.
- A computingset has a name and a level.
- The name is text from 1 to 20 letters.
- The level is one of foundation, core and advanced.
- I keep a list of computingsets.
- I can add a computingset to the list.
- I can change a computingset in the list.
- The list is kept.
- The list is in the order of the name.
- The title of the screen is Computing sets.
- The screen shows the list of computingsets.
- A computingset is marked on the screen when the level is advanced.
- I can show the computingsets where the level is foundation.

## Students

A student belongs to a cohort for registration and most lessons, and separately to a maths set, an english set and a computing set. That separation is the whole point: being advanced at maths says nothing about english. A student counts lates and detentions over time, so patterns show up, and has a dinner choice, because snack ordering below needs to know who eats. I chose school dinner, packed lunch and none. Students log on with their email and see only their own attendance and detentions. The school should be asked whether parents see any of this, because I have not given them a way in.

- Make me a class student in the package school.
- A student has a full name, an email, a year, a dinner, a lates and a detentions.
- The full name is text from 1 to 60 letters.
- The email is text from 3 to 100 letters.
- The year is a number from 7 to 13 with 0 decimal places.
- The dinner is one of schooldinner, packedlunch and none.
- The lates is a number from 0 to 999 with 0 decimal places.
- The detentions is a number from 0 to 999 with 0 decimal places.
- A new student starts with a lates of 0.
- A new student starts with a detentions of 0.
- I can record a late for a student. The lates goes up by 1. Call it recordlate.
- I can record a detention for a student. The detentions goes up by 1. Call it recorddetention.
- I keep a list of students.
- I can add a student to the list.
- I can change a student in the list.
- I can close a student in the list.
- The screen does not show a closed student.
- The list is kept.
- The list is in the order of the full name.
- A student belongs to a cohort.
- A student belongs to a mathsset.
- A student belongs to an englishset.
- A student belongs to a computingset.
- The screen shows how many students a cohort has.
- The screen shows how many students a mathsset has.
- The screen shows how many students an englishset has.
- The screen shows how many students a computingset has.
- The title of the screen is Students.
- The screen shows the list of students.
- I can find a student by the full name.
- I can show the students where the dinner is schooldinner.
- A student is marked on the screen when the lates is over 2.
- A student is marked on the screen when the detentions is over 2.

## Signing in and out, lateness and sickness

Attendance is one record per student per day, because counts that never reset are useless. The record counts sign ins and sign outs separately, and is marked while sign ins are under 2, which is the at least twice a day rule made visible. I chose to read that as two sign ins, morning and afternoon, with sign outs counted alongside; the school should be asked if it meant one in and one out. State carries present, late, sick and absent, so a virus going round shows as a list of sick records that day, and the dinner ordering below can look at it before ordering. What this cannot do is prove the pupil was on the school wifi, or know what time they signed in, so cannot be late is recorded and marked here, not prevented. Both are in the cannot say list, and they matter.

- Make me a class attendance in the package school.
- An attendance has a day label, a state, a signins and a signouts.
- The day label is text from 1 to 20 letters.
- The state is one of expected, present, late, sick and absent.
- The signins is a number from 0 to 9 with 0 decimal places.
- The signouts is a number from 0 to 9 with 0 decimal places.
- A new attendance starts with a state of expected.
- A new attendance starts with a signins of 0.
- A new attendance starts with a signouts of 0.
- I can sign in an attendance. The signins goes up by 1. The state becomes present. Call it signin.
- I can sign out an attendance. The signouts goes up by 1. Call it signout.
- I can mark late an attendance. The state becomes late. Call it marklate.
- I can mark sick an attendance. The state becomes sick. Call it marksick.
- I can mark absent an attendance. The state becomes absent. Call it markabsent.
- In a signin the state must not be sick.
- In a signin the state must not be absent.
- I keep a list of attendances.
- I can add an attendance to the list.
- I can change an attendance in the list.
- The list is kept.
- The newest attendance comes first.
- An attendance remembers the day and the time it was added.
- An attendance belongs to a student.
- The screen shows how many attendances a student has.
- The screen shows the total of the signins of the attendances.
- The title of the screen is Attendance today.
- The screen shows the list of attendances.
- An attendance is marked on the screen when the signins is under 2.
- An attendance is marked on the screen when the state is late.
- An attendance is marked on the screen when the state is sick.
- I can show the attendances where the state is sick.
- I can show the attendances where the state is late.
- I can show the attendances where the state is absent.
- I can show the attendances where the state is expected.

## Detentions

A detention belongs to a student, a teacher, a room and a timeslot, usually after school, though the timeslots from the first essay only run to period 6 and the school should be asked whether detention needs a seventh slot. It starts issued, and must become attended; if it becomes missed, or is still issued when it falls due, it is marked and the pastoral lead is told. I chose due 1 day after it was added, because a detention that drifts for a week means nothing. Adding a detention counts against the student, so repeat offenders are visible on the student list. A sick pupil cannot be given a detention that day only if someone checks the attendance list first; the language cannot join those two facts, and that is in the cannot say list.

- Make me a class detention in the package school.
- A detention has a reason and a progress.
- The reason is text from 1 to 100 letters.
- The progress is one of issued, attended and missed.
- A new detention starts with a progress of issued.
- I can attend a detention. The progress becomes attended. Call it showup.
- I can miss a detention. The progress becomes missed. Call it noshow.
- In a showup the progress must be issued.
- In a noshow the progress must be issued.
- I keep a list of detentions.
- I can add a detention to the list.
- I can change a detention in the list.
- I can close a detention in the list.
- The screen does not show a closed detention.
- The list is kept.
- The newest detention comes first.
- A detention remembers the day and the time it was added.
- A detention belongs to a student.
- A detention belongs to a teacher.
- A detention belongs to a room.
- A detention belongs to a timeslot.
- In a new detention the standing of the teacher must be available.
- When I add a detention I recorddetention the student.
- A detention is due 1 days after it was added.
- A detention is marked on the screen when it is overdue.
- The screen shows the day a detention is due.
- A detention is not overdue when the progress is attended.
- When a detention is overdue I tell the outside pastoral lead.
- A detention is marked on the screen when the progress is missed.
- The screen shows how many detentions a student has.
- The screen shows how many detentions a teacher has.
- The title of the screen is Detentions.
- The screen shows the list of detentions.
- The screen shows only the detentions where the progress is issued.
- I can show the detentions where the progress is missed.
- I can show the detentions where the progress is attended.

## Dinner snacks

Snacks are stock, like the candle shop: portions in, portions ordered out, never below nought, and marked when under 50 so the kitchen sees a low shelf coming. The link to sickness is human for now. The attendance page shows who is sick and the total sign ins, and whoever orders looks at that before typing the quantity, so half the school off with a virus means a smaller order that day. The language cannot work the quantity out from attendance by itself, and cannot stop an order that is plainly too big for the number present. Both are in the cannot say list, because that was the actual request.

- Make me a class snack in the package school.
- A snack has a name, a price and a stock.
- The name is text from 1 to 40 letters.
- The price is a number from 0 to 10 with 2 decimal places.
- The stock is a number from 0 to 9999 with 0 decimal places.
- A new snack starts with a stock of 0.
- The portions is a number from 1 to 999 with 0 decimal places.
- I can take delivery of a snack. The stock goes up by the portions. Call it delivery.
- I can serve a snack. The stock goes down by the portions. Call it serve.
- The stock must not go under 0.
- I keep a list of snacks.
- I can add a snack to the list.
- I can change a snack in the list.
- I can close a snack in the list.
- The screen does not show a closed snack.
- The list is kept.
- The list is in the order of the name.
- The title of the screen is Dinner snacks.
- The screen shows the list of snacks.
- A snack is marked on the screen when the stock is under 50.
- The screen shows the total of the stock of the snacks.
- Make me a class snackorder in the package school.
- A snackorder has a day label and a progress.
- The day label is text from 1 to 20 letters.
- The progress is one of planned, ordered and delivered.
- A new snackorder starts with a progress of planned.
- I can place a snackorder. The progress becomes ordered. Call it place.
- I can receive a snackorder. The progress becomes delivered. Call it receive.
- In a place the progress must be planned.
- In a receive the progress must be ordered.
- I keep a list of snackorders.
- I can add a snackorder to the list.
- I can change a snackorder in the list.
- The list is kept.
- The newest snackorder comes first.
- A snackorder remembers the day and the time it was added.
- A snackorder contains several snacks, each with a quantity and a price.
- The quantity is a number from 1 to 999 with 0 decimal places.
- The value is the quantity times the price.
- When I add a snackorder snack I delivery the snack with the quantity.
- The screen shows the total of the value of the snackorder snacks a snackorder has.
- The title of the screen is Snack orders.
- The screen shows the list of snackorders.
- I can show the snackorders where the progress is planned.

## Sports teams and sports slots

Teams are split from classes, as asked: a team is its own thing, with a coach, and it contains students each with a position and a shirt number, so a pupil can be in a team whatever cohort or set they are in. A sports slot is a training session or fixture for a team, in a room, at a timeslot, with a teacher. The room must be a sportshall, which again cannot say or a field, and a slot cannot be kept from clashing with a lesson in the same hall at the same time. Fixtures against other schools are only a note here; the school should be asked whether away fixtures, travel and opponents need to be real things.

- Make me a class team in the package school.
- A team has a name, a sport and a standing.
- The name is text from 1 to 40 letters.
- The sport is one of football, rugby, netball, hockey, basketball, athletics and swimming.
- The standing is one of active and folded.
- A new team starts with a standing of active.
- I can fold a team. The standing becomes folded. Call it fold.
- In a fold the standing must be active.
- I keep a list of teams.
- I can add a team to the list.
- I can change a team in the list.
- I can close a team in the list.
- The screen does not show a closed team.
- The list is kept.
- The list is in the order of the name.
- A team belongs to a teacher.
- In a new team the standing of the teacher must be available.
- A team contains several students, each with a position and a shirt number.
- The position is text from 1 to 30 letters.
- The shirt number is a number from 1 to 99 with 0 decimal places.
- The screen shows how many team students a team has.
- The title of the screen is Sports teams.
- The screen shows the list of teams.
- I can find a team by the name.
- I can show the teams where the sport is football.
- I can show the teams where the standing is active.
- Make me a class sportslot in the package school.
- A sportslot has a note and a kind.
- The note is text from 0 to 100 letters.
- The kind is one of training and fixture.
- I keep a list of sportslots.
- I can add a sportslot to the list.
- I can change a sportslot in the list.
- I can close a sportslot in the list.
- The screen does not show a closed sportslot.
- The list is kept.
- The oldest sportslot comes first.
- A sportslot belongs to a team.
- A sportslot belongs to a teacher.
- A sportslot belongs to a room.
- A sportslot belongs to a timeslot.
- In a new sportslot the standing of the teacher must be available.
- In a new sportslot the kind of the room must be sportshall.
- In a new sportslot the capacity of the room must not be under 20.
- When I add a sportslot I book the room.
- The screen shows how many sportslots a team has.
- The screen shows how many sportslots a room has.
- The screen shows how many sportslots a timeslot has.
- The title of the screen is Sports slots.
- The screen shows the list of sportslots.
- I can show the sportslots where the kind is fixture.
- I can show the sportslots where the kind is training.

## The teacher who is not allowed with the older girls in gym

This is a safeguarding restriction, so it is modelled as a fact about the teacher, not as a note someone might miss. Teachers gain a gym clearance, cleared or restricted, starting cleared. Ordinary gym lessons stay as they were. Gym lessons for older girls become their own kind, and a new one requires the teacher's gym clearance to be cleared, so the restricted teacher simply cannot be put on one; the attempt is refused, not warned about. I have not written why he is restricted anywhere in the app, and the school should be asked who may see the clearance at all, because that is sensitive. It should also be asked exactly which groups count as older girls, since I have left that to whoever creates these lessons rather than guessing a year. The weakness is obvious and is in the cannot say list: if someone books the lesson as an ordinary gym lesson instead, the rule never fires.

- A teacher has a gym clearance.
- The gym clearance is one of cleared and restricted.
- A new teacher starts with a gym clearance of cleared.
- I can restrict a teacher. The gym clearance becomes restricted. Call it restrict.
- I can clear a teacher. The gym clearance becomes cleared. Call it clear.
- In a restrict the gym clearance must be cleared.
- In a clear the gym clearance must be restricted.
- Make me a class oldergirlsgym in the package school.
- An oldergirlsgym has a note.
- The note is text from 0 to 100 letters.
- I keep a list of oldergirlsgyms.
- I can add an oldergirlsgym to the list.
- I can change an oldergirlsgym in the list.
- I can close an oldergirlsgym in the list.
- The screen does not show a closed oldergirlsgym.
- The list is kept.
- The oldest oldergirlsgym comes first.
- An oldergirlsgym belongs to a subject.
- An oldergirlsgym belongs to a teacher.
- An oldergirlsgym belongs to a room.
- An oldergirlsgym belongs to a cohort.
- An oldergirlsgym belongs to a timeslot.
- In a new oldergirlsgym the standing of the teacher must be available.
- In a new oldergirlsgym the gym clearance of the teacher must be cleared.
- In a new oldergirlsgym the kind of the room must be sportshall.
- In a new oldergirlsgym the capacity of the room must not be under 30.
- In a new oldergirlsgym the room need of the subject must be sportshall.
- When I add an oldergirlsgym I teach the teacher.
- When I add an oldergirlsgym I book the room.
- When I add an oldergirlsgym I attend the cohort.
- When I add an oldergirlsgym I cover the subject.
- The screen shows how many oldergirlsgyms a teacher has.
- The screen shows how many oldergirlsgyms a cohort has.
- The title of the screen is Older girls gym.
- The screen shows the list of oldergirlsgyms.

## Who may do what

The timetabler still builds lessons, sets, teams and sports slots. Attendance and detentions belong to pastoral staff and teachers, snacks to the kitchen, and only the headteacher may restrict or clear a teacher, because that decision should not be casual. Students log on and see only their own attendance and detentions, and can sign themselves in and out, which is the point of the wifi rule, but cannot mark themselves sick or late or excuse a detention. Teachers see their own detentions and sports slots as well as their lessons from before.

- A student logs on with the email.
- Only the timetabler and the headteacher can manage a mathsset.
- Only the timetabler and the headteacher can manage an englishset.
- Only the timetabler and the headteacher can manage a computingset.
- Only the pastoral and the headteacher can manage a student.
- Only the pastoral and the teacher can add and change an attendance.
- Only the pastoral and the teacher can marklate and marksick and markabsent an attendance.
- Only the pastoral and the teacher can manage a detention.
- Only the kitchen and the headteacher can manage a snack.
- Only the kitchen and the headteacher can manage a snackorder.
- Only the timetabler and the headteacher can manage a team.
- Only the timetabler and the headteacher can manage a sportslot.
- Only the timetabler can manage an oldergirlsgym.
- Only the headteacher can restrict and clear a teacher.
- A student sees only the attendances of the student.
- A student sees only the detentions of the student.
- A student can signin and signout an attendance.
- A teacher sees only the detentions of the teacher.
- A teacher sees only the sportslots of the teacher.
- A teacher sees only the oldergirlsgyms of the teacher.

## What I cannot say

The new requests exposed a different set of gaps from the timetable itself: time, place, and totals across many pupils at once. Several of these are the actual heart of what was asked, so they are named plainly.

- I cannot say: signing in only works on the school wifi.
- I cannot say: a sign in after a set time is late by itself.
- I cannot say: a student who has not signed in twice by the end of the day is chased that day.
- I cannot say: a new attendance record is made for every student every morning.
- I cannot say: a late student gets a detention by itself.
- I cannot say: a detention cannot be given to a student who is sick that day.
- I cannot say: the snack order quantity is worked out from how many students are present and eat school dinner.
- I cannot say: an order is refused when half the school is sick and the quantity is plainly too many.
- I cannot say: a sports slot cannot clash with a gym lesson in the same hall at the same time.
- I cannot say: a student cannot be in two teams that train at the same time.
- I cannot say: a student moves set when their attainment changes and their lessons move with them.
- I cannot say: hardly any pupils are good at computing so computing needs fewer advanced groups and more support.
- I cannot say: the restricted teacher cannot be given older girls gym under the ordinary gym lesson kind.
- I cannot say: which cohorts count as older girls is worked out from year and who is in them.
- I cannot say: only some staff may see that a teacher is restricted while others see nothing.