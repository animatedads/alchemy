A 1200-pupil high school needs rooms, slots, classes, sports teams, teachers, students, detentions, dinner snacks, and off-site trips tracked in one clear schedule. In the prose below, each paragraph explains why a rule is needed, followed by the exact `- ` lines that the program reads.

### Rooms and Teaching Spaces

Gym classes need a space suited to physical education, chemistry classes need lab access rather than plain classrooms, and biology exams belong in proper science spaces rather than maths rooms. Tracking each room's facility type and capacity lets us match classes and exams to suitable spaces and prevent double-booking in the same slot.

* Make me a class room in the package school.
* A room has a name, a kind and a capacity.
* The name is text from 1 to 40 letters.
* The kind is one of classroom, lab and gym.
* The capacity is a number from 1 to 100 with 0 decimal places.
* I keep a list of rooms.
* I can add a room to the list.
* I can change a room in the list.
* The list is in the order of the name.
* The list is kept.
* The title of the screen is Rooms.
* The screen shows the list of rooms.

### Time Slots

Every timetable event—regular classes, biology exams, sports team sessions, and detentions—happens in a scheduled slot. Keeping a list of slots allows classes, rooms, and teachers to be booked without two events clashing in the same slot.

* Make me a class slot in the package school.
* A slot has a label and a season.
* The label is text from 1 to 40 letters.
* The season is one of summer and winter.
* I keep a list of slots.
* I can add a slot to the list.
* The list is in the order of the label.
* The list is kept.
* The title of the screen is Slots.
* The screen shows the list of slots.

### Teachers and Supervision Rules

Teachers run classes, exams, sports slots, and detentions, and cannot be in two places in the same slot. Because one teacher is not permitted with older girls in gym class, we record a supervision flag on teachers so older-girls gym sessions are restricted appropriately.

* Make me a class teacher in the package school.
* A teacher has a full name and a gym standing.
* The full name is text from 1 to 40 letters.
* The gym standing is one of unrestricted and restricted.
* A new teacher starts with a gym standing of unrestricted.
* I can restrict a teacher. The gym standing becomes restricted. Call it restrict.
* I keep a list of teachers.
* I can add a teacher to the list.
* The list is in the order of the full name.
* The list is kept.
* The title of the screen is Teachers.
* The screen shows the list of teachers.

### Classes, Exams, and Sports Teams

Classes, exams, and sports teams are separate scheduled activities so sports teams stay split from regular classes while still sharing slots, rooms, and teachers. Each session requires a suitable room type—gym for gym sessions, lab for chemistry classes and biology exams—and cannot double-book a room or teacher in the same slot.

* Make me a class session in the package school.
* A session has a title, an activity type and a room need.
* The title is text from 1 to 50 letters.
* The activity type is one of class, exam, sports team and older girls gym.
* The room need is one of classroom, lab and gym.
* I keep a list of sessions.
* I can add a session to the list.
* I can change a session in the list.
* I can close a session in the list.
* The screen does not show a closed session.
* The list is kept.
* The list is in the order of the title.
* A session belongs to a slot.
* A session belongs to a room.
* A session belongs to a teacher.
* In a new session the kind of the room must be the room need of the session.
* The title of the screen is Timetable.
* The screen shows the list of sessions.
* In a new session the gym standing of the teacher must be unrestricted when the activity type of the session is older girls gym.
* In a new session the room need must be gym when the activity type is older girls gym.
* In a new session the capacity of the room must be at least 40 when the activity type is exam.
* A teacher cannot have two sessions in the same slot.
* A room cannot have two sessions in the same slot.

### Students, Attendance, Strengths, and Detentions

With around 1200 pupils, we track each student's year group, strengths in maths, english, or computing, and attendance status. Students must sign in and sign out at least twice a day over school wifi without being late, and detentions issued to a student must be attended.

* Make me a class student in the package school.
* A student has a full name, a year group, a strength and a wifi checks.
* The full name is text from 1 to 40 letters.
* The year group is a number from 7 to 13 with 0 decimal places.
* The strength is one of maths, english and computing.
* The wifi checks is a number from 0 to 10 with 0 decimal places.
* A new student starts with a wifi checks of 0.
* I can sign a student. The wifi checks goes up by 1. Call it signin.
* I keep a list of students.
* I can add a student to the list.
* I can change a student in the list.
* The list is in the order of the full name.
* The list is kept.
* The title of the screen is Students.
* The screen shows the list of students.

Detentions belong to a student and are marked attended once the pupil shows up.

* Make me a class detention in the package school.
* A detention has a reason and a status.
* The reason is text from 1 to 60 letters.
* The status is one of pending and attended.
* A new detention starts with a status of pending.
* I can attend a detention. The status becomes attended. Call it attend.
* A detention belongs to a student.
* I keep a list of detentions.
* I can add a detention to the list.
* The list is kept.
* The title of the screen is Detentions.
* The screen shows the list of detentions.

### School Dinner Snacks and Illness Stock

If a virus spreads and many pupils are absent, ordering too many school dinner snacks wastes stock. We keep a snack supply count that goes up when stock is ordered and goes down when snacks are served, never dropping below zero.

* Make me a class snack in the package school.
* A snack has a name and a supply.
* The name is text from 1 to 30 letters.
* The supply is a number from 0 to 5000 with 0 decimal places.
* A new snack starts with a supply of 0.
* The portions is a number from 1 to 1000 with 0 decimal places.
* I can order a snack. The supply goes up by the portions. Call it restock.
* I can serve a snack. The supply goes down by the portions. Call it serve.
* The supply must not go under 0.
* I keep a list of snacks.
* I can add a snack to the list.
* I can change a snack in the list.
* The list is in the order of the name.
* The list is kept.
* The title of the screen is Dinner Snacks.
* The screen shows the list of snacks.

### Year 9 Work Experience and Camp Trips

Year 9 pupils spend a week each term on work experience away from school, where their employer writes a report and needs a reminder three weeks before it is due. Every year group also goes to camp for one week a year—younger pupils in summer and older pupils in winter.

* Make me a class placement in the package school.
* A placement has a employer name and a report status.
* The employer name is text from 1 to 50 letters.
* The report status is one of pending and received.
* A new placement starts with a report status of pending.
* I can complete a placement. The report status becomes received. Call it receive.
* A placement belongs to a student.
* A placement is due 21 days after it was added.
* A placement is marked on the screen when it is overdue.
* The screen shows the day a placement is due.
* A placement is not overdue when the report status is received.
* When a placement is overdue I tell the outside employer reminder.
* I keep a list of placements.
* I can add a placement to the list.
* The list is kept.
* The title of the screen is Work Experience.
* The screen shows the list of placements.
* Make me a class camp in the package school.
* A camp has a title and a weather focus.
* The title is text from 1 to 40 letters.
* The weather focus is one of leeches and frostbite.
* A camp belongs to a slot.
* In a new camp the weather focus of the camp must be leeches when the season of the slot is summer.
* In a new camp the weather focus of the camp must be frostbite when the season of the slot is winter.
* I keep a list of camps.
* I can add a camp to the list.
* The list is kept.
* The title of the screen is Camps.
* The screen shows the list of camps.

### Access and Permissions

Staff and teachers log in so only authorized people manage school data, while teachers can view and schedule timetable sessions.

* The app needs a log on.
* The accounts are kept in the database.
* Only the admin can add and change a room, a teacher, a student and a snack.
* Only the admin and the teacher can add and change a session.
* A teacher can see a student.

### Limits of the Language

Some finer-grained timing, conditional rules, and exact device checks cannot be expressed directly in these shapes.

* I cannot say: a student must sign in and sign out at least twice per day over school wifi without being late.
* I cannot say: a specific teacher is barred only from older girls gym sessions while still teaching other sessions.
* I cannot say: year 9 automatically leaves normal classes for one full week every term.
* I cannot say: summer camps for younger years and winter camps for older years are enforced by age or year group.
* I cannot say: snack orders automatically scale down based on live daily pupil illness absences.