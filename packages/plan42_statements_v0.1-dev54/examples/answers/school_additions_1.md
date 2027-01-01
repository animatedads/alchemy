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