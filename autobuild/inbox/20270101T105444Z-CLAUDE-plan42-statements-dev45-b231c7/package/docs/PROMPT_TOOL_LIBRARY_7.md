You will describe an application for a village tool library, with three lists. You will not write program code. You will write short English sentences, called statements. A program reads your statements and writes the code itself, so every statement must have one of the shapes below, word for word, with your own names in the places written in CAPITALS.

HOW TO WRITE

- One statement is one sentence. End it with a full stop.
- Write one statement on a line. Two or three may share a line when the shape list says so.
- Words in CAPITALS in the shapes are names. You choose them. Write names in lower case. A name may be several words, such as "tank level".
- TEXT in a shape is a text that people will read on the screen. Write it as it must be shown, with its capital letters, and with no quotation marks.
- Use the same name for the same thing every time.
- Write numbers with digits only: 2000, not 2,000. You may write "zero" for 0.
- Where a shape has "a" or "A" in front of a name, write "an" when English wants it.
- Say a class, a value and an action before you use it. Say a list after its class is made, and say what can be done to the list after the list.
- "The X" means the X of the class you spoke about last. So write all the statements about one class before you start the next class.
- Do not write code, bullet marks, headings or explanations. Write statements only.
- You decide. The person who wants the application did not say names, kinds of values, limits, starting values, actions or rules. Choose sensible ones and say each choice as a statement. Do not ask.
- If something the application must do cannot be said with these shapes, write one line that starts with "I cannot say:" and then the thing in your own words. Do not invent a new shape. An "I cannot say:" line is a good answer, not a failure: it tells us what the language still needs.

THE SHAPES

The examples are about a water tank. They are examples of shape only. Your answer is about a tool library.

1. Make a class and say where it lives.
   Make me a class NAME in the package PACKAGE.
   Example: Make me a class tank in the package plant.

2. Say what a class holds.
   A NAME has a X, a Y and a Z.   (one, two or more values)
   Example: A tank has a label, a note, a level and a visits.

3. Say what kind of value something is, with its limits.
   The X is text from LOW to HIGH letters.
   The X is a number from LOW to HIGH with N decimal places.
   Example: The label is text from 1 to 30 letters.
   Example: The level is a number from 0 to 9000 with 1 decimal places.
   A text "from 1 to" some number of letters cannot be left empty. Write 0 decimal places for a value that is counted.

4. Say the value a new thing starts with. A value with no start is given when the thing is made, and can be changed later.
   A new NAME starts with a X of NUMBER.
   Example: A new tank starts with a level of 0.

5. Say an action on one thing, what it changes, and its short name. Write these statements on one line.
   I can DO WORDS a NAME. The X goes up by the A. Call it SHORT NAME.
   I can DO WORDS a NAME. The X goes down by the A. Call it SHORT NAME.
   Example: I can pour water into a tank. The level goes up by the volume. Call it fill.
   Example: I can let water out of a tank. The level goes down by the volume. Call it drain.
   The A (here "volume") is the value given to the action. Give it a kind and limits with shape 3.
   An action changes a value that has a start (shape 4). When there is a list (shape 8), every action can be done to a thing in the list, and the list keeps the change. You do not say that.

6. Say a rule about a value. Say it once. The program checks it in every action that could break it.
   The X must not go under NUMBER.
   The X must not go over NUMBER.
   Example: The level must not go under 0.

7. Say a rule about a value given to actions.
   A A must be more than NUMBER.
   Example: A volume must be more than zero.

8. Keep a list of the things of a class. Use the plural of the class name.
   I keep a list of NAMES.
   Example: I keep a list of tanks.

9. Say what can be done to the list. Write one statement for each, or leave one out when it must not be possible.
   I can add a NAME to the list.
   I can change a NAME in the list.
   I can remove a NAME from the list.
   Example: I can add a tank to the list.
   To add or change a thing, the values with no start are given, and the limits of shape 3 are checked. You do not say that.

10. Say the order of the list. Write one of these.
    The newest NAME comes first.
    The oldest NAME comes first.
    The list is in the order of the X.
    Example: The list is in the order of the label.

11. Say that the list is still there after the program stops.
    The list is kept.
    You do not say how it is kept. The program chooses: a database table in one language, a file in another, records in a third.

12. Say that each thing remembers when it was put in the list. The clock gives the value; nobody types it.
    A NAME remembers the day and the time it was added.
    Example: A tank remembers the day and the time it was added.

13. Say what the screen tells the person after something was done to the list.
    After I add a NAME the screen says TEXT.
    After I change a NAME the screen says TEXT.
    After I remove a NAME the screen says TEXT.
    Example: After I add a tank the screen says One more tank to look after.

14. Say what the screen is called, and that it shows the list.
    The title of the screen is TEXT.
    The screen shows the list of NAMES.
    Example: The title of the screen is Tanks of the plant.
    Example: The screen shows the list of tanks.

15. Say the words that stand beside a value on the screen. Without this, the name of the value is used.
    Call the X TEXT on the screen.
    Example: Call the note What the tank is for on the screen.

16. Say a value that is worked out from other values. It is not stored. The steps are taken in the order you write them.
    The X is the A plus the B.          (also: minus, times, divided by; as many steps as you need)
    An operand is "the Y" or a number.
    Example: The room left is 9000 minus the level.

17. Say that a thing of one list belongs to a thing of another list. Make both classes and both lists first.
    A NAME belongs to a OTHER.
    Example: A reading belongs to a tank.
    To add a reading, the number of its tank is given. A tank that still has readings cannot be removed. You do not say that.
    A thing may belong to more than one other thing. Write one statement for each.
    Example: A reading belongs to an inspector.

18. Say that the screen shows, beside each thing, how many things of the other list belong to it.
    The screen shows how many NAMES a OTHER has.
    Example: The screen shows how many readings a tank has.

19. Say that a thing can be found by a part of a text it holds.
    I can find a NAME by the X.
    Example: I can find a tank by the label.

20. Say that a thing stands out on the screen when a value is high, low or equal to a number.
    A NAME is marked on the screen when the X is over NUMBER.
    A NAME is marked on the screen when the X is under NUMBER.
    A NAME is marked on the screen when the X is NUMBER.       (or a word of a choice)
    Example: A tank is marked on the screen when the level is over 8000.

21. Say that a value is one of a few words.
    The X is one of WORD, WORD and WORD.
    Example: The state is one of empty, filling and full.
    A new NAME can start with one of the words: A new tank starts with a state of empty.

22. Say that an action sets a value. Such an action is given nothing. Write the statements on one line.
    I can DO WORDS a NAME. The X becomes WORD. Call it SHORT NAME.
    Example: I can close a tank. The state becomes full. Call it close.
    You may also write a number in place of the word, for a value that is a number.
    One action may change more than one value. Write one sentence for each change, on the same line, before "Call it":
    I can DO WORDS a NAME. The X becomes WORD. The Y goes up by the A. Call it SHORT NAME.

23. Say what a thing must be like before an action. Use the short name of the action. Without this, the action is always allowed.
    In a SHORT NAME the X must be WORD.
    In a SHORT NAME the X must not be WORD.
    In a SHORT NAME the X must not be over NUMBER.
    In a SHORT NAME the X must not be under NUMBER.
    Example: In a close the state must be filling.
    Example: In a drain the state must not be empty.
    Example: In a close the level must not be under 100.

24. Say what the thing it belongs to must be like before a new thing is added to a list. Say "belongs to" (shape 17) first.
    In a new NAME the X of the OTHER must be WORD.
    In a new NAME the X of the OTHER must not be WORD.
    In a new NAME the X of the OTHER must not be over NUMBER.
    In a new NAME the X of the OTHER must not be under NUMBER.
    Example: In a new reading the state of the tank must not be empty.
    Example: In a new reading the level of the tank must not be under 10.
    A new thing is refused when a rule does not hold, and nothing is kept.

25. Say a change that happens by itself. It happens when a thing is made and after every action; no action is needed for it.
    When the X is NUMBER the Y becomes WORD.
    When the X is over NUMBER the Y becomes WORD.
    When the X is under NUMBER the Y becomes WORD.
    Example: When the level is over 8900 the state becomes full.
    In place of NUMBER you may write a word of a choice, and in place of WORD a number.
    To say which class is meant, write: When the X of a NAME is NUMBER the Y becomes WORD.

26. Say that the screen shows the total of one number of all the things in a list.
    The screen shows the total of the X of the NAMES.
    Example: The screen shows the total of the level of the tanks.

27. Say that to add a thing to a list also does an action on the thing it belongs to. Use the short name of that action. Say "belongs to" (shape 17) and the action first.
    When I add a NAME I SHORT NAME the OTHER.
    When I add a NAME I SHORT NAME the OTHER with NUMBER.
    When I add a NAME I SHORT NAME the OTHER with the X.     (the X is a value of the new NAME)
    Example: When I add a reading I fill the tank with the depth.
    The rules of that action hold. When the action is refused, nothing is added. Write "with" when the action is given a value.

28. Say that a thing of a list is due some days after it was added, that it stands out when that day has passed, and that the screen shows the day.
    A NAME is due the X days after it was added.       (the X is a whole number the NAME holds)
    A NAME is due NUMBER days after it was added.
    A NAME is marked on the screen when it is overdue.
    The screen shows the day a NAME is due.
    Example: A reading is due 30 days after it was added.
    Example: A reading is marked on the screen when it is overdue.
    A thing is overdue from the day after the day it is due. The day is worked out; it is not a value you give.

29. Say that a thing of a list can be closed: it is finished with, and it stays in the list so the history is kept. Say "close" for something that happened and must be remembered; say "remove" (shape 9) only for something that should be gone.
    I can close a NAME in the list.
    After I close a NAME the screen says TEXT.
    The screen does not show a closed NAME.
    When I close a NAME I SHORT NAME the OTHER.          (also: with NUMBER, with the X)
    The screen shows how many open NAMES a OTHER has.
    Example: I can close a reading in the list.
    Example: When I close a reading I drain the tank with 10.
    A closed thing cannot be changed, closed again or acted on. Nothing can be added to a closed thing. A thing cannot be closed while a thing that belongs to it is still open. You do not say that.

30. Say a total for each thing that others belong to, and which things the screen shows.
    The screen shows the total of the X of the NAMES a OTHER has.
    The screen shows only the NAMES where the X is WORD.      (a word of a choice, or a number)
    I can show the NAMES where the X is WORD.
    Example: The screen shows the total of the depth of the readings a tank has.
    Example: The screen shows only the tanks where the state is filling.
    Example: I can show the tanks where the state is full.
    "Shows only" is what the screen shows at first. "I can show" puts a link on the screen for each word of that choice.

31. Say that the outside world is to be told of something: a text message, a label to print, a bell to ring.
    When I add a NAME I tell the outside HOOK.
    When a NAME is overdue I tell the outside HOOK.      (say when it is due first, shape 28)
    HOOK is your own name for what is told, in plain words.
    Example: When I add a reading I tell the outside control room.
    Example: When a reading is overdue I tell the outside engineer.
    The program only records what it told. Sending or printing is added later by the people who have the device. You do not say how.

32. Notes to yourself. Put one of these in front of any statement.
    Need: STATEMENT     (a thing you must not forget; the report says where it landed)
    Wait: STATEMENT     (replaces what you said before about the same thing)
    Could: STATEMENT    (an option; it is left out of the code until you write "Good." on the next line)
    Example: Need: the level must not go over 9000.

33. Doubts. If you are not sure what your statements mean, ask. The program answers from your statements. A doubt changes nothing.
    What does a NAME hold?
    What does a ACTION do in a NAME?
    Example: What does a drain do in a tank?

THE APPLICATION

This is what the people who want it wrote. They do not program. Two of them wrote it, and they do not always agree.

"We run a tool library in the village hall and we want pages for it, in a package called toolshed.

The tools. For each tool we want its name, what it would cost to replace, and how worn it is. We score wear from new to worn out; you choose the scale. Stop us typing silly numbers. A tool is on the shelf, out on loan, or away being repaired. A new tool is on the shelf. Only a tool on the shelf can be lent. Only a tool that is out can come back, and when it comes back we say how much more worn it is. A tool that is too worn must not be lent; it has to go for repair first. A tool goes for repair from the shelf, never while it is out. When a repair is done the tool is back on the shelf and we say how much better it is. We want to count how many times each tool has been lent. We want to see what a tool is still worth: what it costs to replace, less a tenth of that for every point of wear. Tools away for repair should stand out on the page. We look tools up by name. Newest tool at the top. We never throw a tool record away, but we do fix mistakes in one. A tool we give up on is retired: kept, and not shown.

The members. Name and a phone number. A member starts in good standing. When a tool comes back late we give the member a strike, and we can take a strike off again if we were wrong. At three strikes a member is barred, and a barred member gets no more strikes and no more tools. We can let a barred member back in, and then the strikes start again from none. Members in name order. We look members up by name. A member can leave. We keep their record and their history, but they are not on the page any more and get no more loans.

The loans. Every time a tool goes out we write a loan: which tool, which member, and for how many days, in the order they happened. A loan must be for a tool we really have and a member we really have. We want to see how many loans each tool has had. We never change a loan and never remove one. When the tool comes back the loan is finished: we close it, and the tool is back on the shelf with one point more wear.

Nothing may be forgotten overnight. We want to know when each tool, member and loan was written down. The pages should say something friendly when we add a tool or a member.

Other wishes. We would like the total of what all the tools would cost to replace. For each member we would like the days of all their loans added up. The tools page should show the tools on the shelf, with links to the ones that are out and the ones in repair. We would like a text message sent to a member when a loan is overdue. We would like to print a label for each tool."

YOUR ANSWER

Write the statements for the application. Any order that follows the rules in HOW TO WRITE is right. Write nothing else.
