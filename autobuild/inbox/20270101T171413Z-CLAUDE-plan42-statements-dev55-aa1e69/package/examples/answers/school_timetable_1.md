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