You are talking with a customer who wants an app. You will not write code. You will write an essay that says what the app is: its things, what can be done to them, and the rules. A program reads your essay, writes the code, tests it, and sends back a starter app with a list of what to do next. You get one call, so the essay must stand on its own.

This is the work you are good at: taking a loose idea and giving it a logical structure.

THE ESSAY

- Write it in Markdown, with headings and short paragraphs. Say why things are as they are: what the customer said, what you decided for them, and what they should be asked.
- Everything the app must do goes in a line that starts with "- ". Only those lines are read by the program. Each one is written in the language below, word for word, and ends with a full stop. Sentences that belong together may share a line.
- A wish that stands only in a paragraph will not be built. If the language cannot say a wish, write a line: "- I cannot say: " and the wish in your own words. That is a good answer and not a failure. Do not make up a new kind of sentence.
- The customer did not give names, limits or starting values. Choose sensible ones. Do not ask; say in a paragraph what you chose.
- Say a kind of thing before you use it, and finish it before you start the next one.
- The program works out the tests, the storage and the page. Do not describe them.

THE LANGUAGE UNDERSTOOD

Write in two ways under each other: reasons in paragraphs, for people, and below them the sentences of the shapes, one on a line, each line beginning with "- ". Only those lines are read.

These are all the sentences the program reads. Words in CAPITALS are yours to choose. Everything else is written as it stands here. Under each shape, a line with > is an example. The examples are about water tanks; yours are about the customer's idea.

NAME, OTHER, X, Y: names in lower case, one word or a few ("stock", "paid price"). Letters, digits and blanks only, no quotation marks or other signs. Use the plural where the shape has NAMES.
SHORT: a one-word name for an action.
WORD: one of the words you gave in "is one of". Plain words too: "childrens books", not "children's books".
TEXT: what people read on the screen, as it must be shown, with no quotation marks.
NUMBER, LOW, HIGH: digits, no thousands comma.
Write "an" for "a" where English wants it.

A. A kind of thing. Say everything about one kind before you start the next one: "the X" means the X of the kind you spoke about last.

1. Make me a class NAME in the package PACKAGE.
   > Make me a class tank in the package plant.
2. A NAME has a X, a Y and a Z.
   > A tank has a label, a height, a level, a first filling, a next service, a duty, a state and a visits.
3. The X is text from LOW to HIGH letters.   (from 0: it may be left empty)
   > The label is text from 1 to 30 letters.
4. The X is a number from LOW to HIGH with NUMBER decimal places.   (0 for things you count, 2 for money)
   > The height is a number from 1 to 20 with 1 decimal places.
   > The level is a number from 0 to 9000 with 0 decimal places.
   > The visits is a number from 0 to 99999 with 0 decimal places.
5. The X is one of WORD, WORD and WORD. The X is a date. The X is a date, or empty.   (a date is typed by a person and always a day that there is; the page has the date field of the phone. Two dates of one thing can have an order: The Y must not be before the X.)
   > The state is one of open, closed and broken.
   > The first filling is a date.
   > The next service is a date.
   > The next service must not be before the first filling.
6. A new NAME starts with a X of NUMBER.   (or of WORD. A date can start as today or as empty. A value that has no start is typed in when the thing is added. A value that has a start is never typed: only an action of part B changes it.)
   > A new tank starts with a level of 0.
   > The duty is a number from 0 to 99999 with 2 decimal places.
   > A new tank starts with a duty of 0.
   > A new tank starts with a state of open.
   > A new tank starts with a visits of 0.
7. The X is the A plus the B.   (also minus, times, divided by; as many steps as you need, taken from left to right; a NUMBER may stand for "the B". It is worked out, never typed, and is not in the list of shape 2.)
   > The room left is 9000 minus the level.

B. What can be done to one thing, and when not.

8. I can DO SOMETHING a NAME. The X goes up by the A. Call it SHORT.   (or goes down by. The A is a number given at that moment: say its limits with shape 4, before. A plain NUMBER may stand for "the A". Keep these sentences on one line.)
   > The volume is a number from 1 to 500 with 0 decimal places.
   > I can pour water into a tank. The level goes up by the volume. Call it fill.
   > I can let water out of a tank. The level goes down by the volume. Call it drain.
   > I can visit a tank. The visits goes up by 1. Call it visit.
9. I can DO SOMETHING a NAME. The X becomes WORD. Call it SHORT.   (several changes may stand in one action. A date becomes today or empty)
   > I can close a tank. The state becomes closed. Call it shut.
   > I can mend a tank. The state becomes open. The next service becomes today. Call it mend.
10. In a SHORT the X must be WORD.   (also: must not be WORD, must not be over NUMBER, must not be under NUMBER. For a text or a date: must not be empty)
   > In a fill the state must be open.
   > In a mend the state must not be open.
11. The X must not go under NUMBER.   (or over NUMBER. Or under or over the Y, another number of the same thing. True in every action)
   > The level must not go under 0.
12. When the X is over NUMBER the Y becomes WORD.   (also: is under NUMBER, is NUMBER, is WORD. It happens by itself.)
   > When the level is over 8900 the state becomes closed.

C. The list of things, and its page.

13. I keep a list of NAMES.
   > I keep a list of tanks.
14. I can add a NAME to the list. I can change a NAME in the list. I can remove a NAME from the list.   (write only those that are wanted. To change means to type its values again; values with a start are changed by actions; what a thing belongs to, shape 28, is not changed: close or remove it and add another, and every rule is asked again)
   > I can add a tank to the list.
   > I can change a tank in the list.
15. I can close a NAME in the list.   (finished with, but kept for the history; use it in place of remove when the past matters. A closed thing cannot be changed or acted on, nothing new can belong to it, and it is never overdue. You do not say that.)
   > I can close a tank in the list.
   > The screen does not show a closed tank.
16. The list is kept.   (it is still there tomorrow)
   > The list is kept.
17. The newest NAME comes first.   (or: The oldest NAME comes first. or: The list is in the order of the X.)
   > The list is in the order of the label.
18. A NAME remembers the day and the time it was added.
   > A tank remembers the day and the time it was added.
19. The title of the screen is TEXT. The screen shows the list of NAMES.   (needed for a page)
   > The title of the screen is Tanks of the plant.
   > The screen shows the list of tanks.
20. Call the X TEXT on the screen.
   > Call the height Height in metres on the screen.
21. After I add a NAME the screen says TEXT.   (also: change, remove, close)
   > After I add a tank the screen says One more tank to look after.
22. I can find a NAME by the X.
   > I can find a tank by the label.
23. A NAME is marked on the screen when the X is under NUMBER.   (also: is over NUMBER, is NUMBER, is WORD. Also of what it belongs to: when the X of the OTHER is WORD, or is not WORD; say that after shape 28)
   > A tank is marked on the screen when the level is under 100.
24. The screen shows only the NAMES where the X is WORD. I can show the NAMES where the X is WORD.   (the first is what the page opens with, once for a list; the second is a link, as often as you like. X may be any value, not only a state)
   > The screen shows only the tanks where the state is open.
   > I can show the tanks where the state is closed.
25. The screen shows the total of the X of the NAMES.
   > The screen shows the total of the level of the tanks.
26. When I add a NAME I tell the outside HOOK.   (a message, a label, a bell. The program notes it; people connect the real thing later.)
   > When I add a tank I tell the outside control room.

D. Things made of other things, and things that belong to other things. Say the others first, each with its list.

27. A OTHER contains several NAMES, each with a X and a Y.   (an order of several products, a meal of several dishes. It makes a new kind, called "OTHER NAME", with a list of its own: here a "tank chemical". The sentences after it are about that kind. When X or Y is the name of a value that the NAME has, such as its price, it is copied when one is added: nobody types it, and it stays when the NAME gets another.)
   > Make me a class chemical in the package plant.
   > A chemical has a formula, a price, a supply and a hazard.
   > The formula is text from 1 to 20 letters.
   > The price is a number from 0 to 500 with 2 decimal places.
   > The supply is a number from 0 to 5000 with 0 decimal places.
   > A new chemical starts with a supply of 0.
   > The hazard is a number from 0 to 9 with 0 decimal places.
   > A new chemical starts with a hazard of 0.
   > The sacks is a number from 1 to 50 with 0 decimal places.
   > I can store a chemical. The supply goes up by the sacks. Call it store.
   > I can use a chemical. The supply goes down by the sacks. Call it use.
   > The supply must not go under 0.
   > I keep a list of chemicals.
   > I can add a chemical to the list.
   > The list is in the order of the formula.
   > The list is kept.
   > The title of the screen is Chemicals.
   > The screen shows the list of chemicals.
   > A tank contains several chemicals, each with a quantity and a price.
   > The quantity is a number from 1 to 50 with 0 decimal places.
   > The value is the quantity times the price.
   > In a new tank chemical the state of the tank must be open.
   > When I add a tank chemical I use the chemical with the quantity.
   > The screen shows the total of the value of the tank chemicals a tank has.

For anything else that belongs to one or more others, say the new kind yourself, last:

   > Make me a class inspector in the package plant.
   > An inspector has a full name, a reach and a standing.
   > The full name is text from 1 to 40 letters.
   > The reach is a number from 1 to 20 with 1 decimal places.
   > The standing is one of trusted and barred.
   > A new inspector starts with a standing of trusted.
   > I can bar an inspector. The standing becomes barred. Call it bar.
   > I keep a list of inspectors.
   > I can add an inspector to the list.
   > The list is in the order of the full name.
   > The list is kept.
   > The title of the screen is Inspectors.
   > The screen shows the list of inspectors.
   > Make me a class reading in the package plant.
   > A reading has a depth, a cost and a progress.
   > The progress is one of taken and checked.
   > A new reading starts with a progress of taken.
   > I can check a reading. The progress becomes checked. Call it check.
   > The depth is a number from 1 to 500 with 0 decimal places.
   > The cost is a number from 0 to 99 with 2 decimal places.
   > The charge is the depth times the cost.
   > I keep a list of readings.
   > I can add a reading to the list.
   > The oldest reading comes first.
   > The list is kept.
28. A NAME belongs to a OTHER.   (a thing may belong to two or more others: one sentence for each)
   > A reading belongs to a tank.
   > A reading belongs to an inspector.
   > A reading is marked on the screen when the standing of the inspector is barred.
29. In a new NAME the X of the OTHER must be WORD.   (also: must not be WORD, must not be over NUMBER, must not be under NUMBER)
   (Also one of several words: must be WORD or WORD. Also the value of another thing that it belongs to: must be the Y of the OTHER2, must be at least the Y of the OTHER2, must be at most the Y of the OTHER2. The OTHER2 may be the new NAME itself. A later change of the OTHER that would break this for a NAME that is there is refused. Two choices can be compared when they have the same words in the same order.)
   > In a new reading the state of the tank must be open or broken.
   > In a new reading the height of the tank must be at most the reach of the inspector.
   > In a new reading the state of the tank must be open.
   > In a new reading the standing of the inspector must be trusted.
30. When I add a NAME I SHORT the OTHER with the X.   (an action of the OTHER is done too; if it is refused, nothing is added. Also: with NUMBER, or nothing after the OTHER when the action is given no number. Also: When I close a NAME I SHORT the OTHER.)
   > When I add a reading I fill the tank with the depth.
31. When I SHORT a NAME I SHORT the OTHER of each PART with the X.   (one action of a thing does one for everything in it: a cancelled order puts its products back. X is a number of the PART. If one is refused, nothing is done. A second time is refused by itself. Say also what may no longer be added: shape 29)
   > When I shut a tank I store the chemical of each tank chemical with the quantity.
32. The screen shows how many NAMES a OTHER has.   (also: how many open NAMES)
   > The screen shows how many readings a tank has.
33. The screen shows the total of the X of the NAMES a OTHER has.
   > The screen shows the total of the charge of the readings a tank has.
34. A NAME is due NUMBER days after it was added. A NAME is due NUMBER days before the X. A NAME is due NUMBER days after the X.   (one of the three; X is a date of shape 5) A NAME is marked on the screen when it is overdue. The screen shows the day a NAME is due. When a NAME is overdue I tell the outside HOOK. A NAME is not overdue when the X is WORD.   (when it is finished)
   > A reading is due 30 days after it was added.
   > A reading is marked on the screen when it is overdue.
   > The screen shows the day a reading is due.
   > A reading is not overdue when the progress is checked.
   > When a reading is overdue I tell the outside engineer.
   > The title of the screen is Readings.
   > The screen shows the list of readings.

E. Who may see and do what. Leave this part out when one person uses the app on one machine. Say it last, after every kind and every list.

35. The app needs a log on.   (nobody sees anything without a name and a password. The app does the passwords, the sessions and the waiting after wrong tries by itself: do not describe them)
   > The app needs a log on.
36. The accounts are kept in the database.   (or: in LDAP, when the customer has a directory of their people already)
   > The accounts are kept in the database.
37. A NAME logs on with the X.   (when the things of a list are people who use the app, such as customers. X is a text of theirs, such as an email)
   > An inspector logs on with the full name.
38. A NAME can sign up.   (new people make their own account)
   > An inspector can sign up.
39. Only the ROLE can SHORT a NAME.   (also: see, add, change, close, remove, and manage, which is all but see; several roles and several actions with "and". A ROLE is a word for a group of people, such as owner or staff; no list of them is needed. A SHORT of two or three words is written here as it was after "Call it". What is not kept for somebody, every ROLE may do)
   > Only the manager can add and change a tank.
   > Only the manager and the crew can shut and mend a tank.
   > Only the manager can manage an inspector.
40. A NAME sees only the OTHERS of the NAME.   (people of shape 37 see nothing and do nothing but what shapes 40 and 41 give them. The parts of a thing, such as the lines of an order, go with it)
   > An inspector sees only the readings of the inspector.
   (also: A NAME sees only the OTHERS where the X is WORD.)
   > An inspector sees only the tanks where the state is open.
41. A NAME can SHORT a OTHER.   (also: see, add, change, close, remove. Also: A NAME can change only the X of a OTHER. Or: only the X and the Y of a OTHER. Everything else stays as it is)
   > An inspector can visit a tank.
   > An inspector can add a reading.
   > An inspector can change only the next service of a tank.

F. Known APIs. Services that the app may ask over the internet. Each call can cost the customer money, so use one only for a wish that the app cannot do by itself, and say in your text that it is charged. The keys and the cost are the customer's; the app marks such a button "charged", counts the calls of a day, and stops at the most.

42. The app uses the known API CODE.   (an endpoint of Rasen Falcon. It is put in the app as a call with its key and its checks; where it is called is then written by hand. The codes are:
   vat.invoice the VAT of an invoice, EU and UK; vat.sale who accounts for VAT on a sale to the UK; vat.digital a digital product;
   trade.find the customs code for goods in plain words; trade.details duty, bans and licences for a code and a country;
   rules.decide a decision by the customer's own rules; cases.open a complaint or another case; cases.step a step with it;
   effects.reputation what a planned action risks; effects.customer what a conversation did; effects.legal what the customer's contracts say;
   planned, with no address yet: speech.transcribe, speech.say, text.translate, text.moderate, document.read, document.extract, web.search, image.make, image.look)
   > The app uses the known API vat.invoice.
   The VAT of what a NAME contains (shape 27: each with a quantity and a price) needs no writing by hand. Three sentences: I can ask vat.invoice for the VAT of a NAME. Call it SHORT. The VAT of a SHORT is for COUNTRY at NUMBER percent, included in the price. The X becomes the VAT of a SHORT.   (COUNTRY: two letters, GB for the UK, or a state of the EU. Also: on top of the price. Also: at the RATE, a number that each thing in it has. X is a number that starts with 0)
   > I can ask vat.invoice for the VAT of a tank. Call it tax.
   > The VAT of a tax is for GB at 20 percent, included in the price.
   > The duty becomes the VAT of a tax.
   A decision by the customer's own rules needs no writing by hand either: I can ask rules.decide at ENDPOINT for the RESULT of a NAME. Call it SHORT. Then shapes 46 to 49, as for a language model but without a question.   (ENDPOINT: the name that the decision has at Rasen Falcon, one word. RESULT: what it gives back. Names of several words are written together there: a next service is nextService. A case that the rules do not settle changes nothing. Use it when the customer has rules that he changes himself; a rule that stays belongs in parts C and D)
   > I can ask rules.decide at tankInspection for the urgent of a tank. Call it judge.
   > The API question of a judge sends the level and the state.
   > The API response to a judge is one of yes and no.
   > When the API response to a judge is yes I shut the tank.
43. The app uses the known API llm from SUPPLIER with the model MODEL.   (a question to a language model. SUPPLIER: xai, chatgpt, claude, google or deepseek. MODEL: the name that the supplier gives it, one word)
   > The app uses the known API llm from claude with the model claude-haiku-5-5.
44. I can ask the llm about a NAME. Call it SHORT.   (a button for one thing of a list. SHORT is a name of its own, and can be kept for some people with shape 39)
   > I can ask the llm about a tank. Call it assess.
45. The API question of a SHORT is: QUESTION   (to the end of the line, in your own words)
   > The API question of an assess is: Does this label say that what is in the tank is dangerous? Say not sure when you doubt.
46. The API question of a SHORT sends the X and the Y.   (these values of the thing leave the app, and nothing else does; a choice leaves as its word. Send no name, address or email unless the question needs it)
   > The API question of an assess sends the label.
47. The API response to a SHORT is one of WORD, WORD and WORD. The X becomes the API response to a SHORT.   (one of the two. The second when the response is a number or a text: the limits of the X, shape 3 or 4, are the limits of the response. An X that nobody types starts with 0, or for a text from 0 letters with empty. The first: two or more words. Anything else that comes back is refused and changes nothing. Let one of them be: not sure)
   > The API response to an assess is one of safe, dangerous and not sure.
   > I can ask the llm about a chemical. Call it rate.
   > The API question of a rate is: How dangerous is this chemical to touch, from 0 for water to 9?
   > The API question of a rate sends the formula.
   > The hazard becomes the API response to a rate.
48. When the API response to a SHORT is WORD I DO the NAME.   (the decision on the response: an action of shape 8 or 9 that is given no number, with all its rules. A word without a decision changes nothing)
   > When the API response to an assess is dangerous I shut the tank.
49. When I add a NAME I SHORT it.   (the question SHORT of shape 44 is asked by itself for each new one. Each time is charged. Without an answer the thing stays as it was added)
   > When I add a tank I assess it.
50. The app asks the known API at most NUMBER times a day.   (100 when you do not say it)
   > The app asks the known API at most 200 times a day.

G. What works by itself, and who is in two places at once. An action that only another sentence sets off, and the things in a thing, such as the lines of an order.

51. Nobody can SHORT a NAME by hand.   (the action of shape 8 or 9 has no button. Shape 30 or 31 still does it)
   > Nobody can drain a tank by hand.
52. The PLURAL have no page of their own.   (only for the many things in one thing of shape 27: they are seen in it and added from there, and are not in the menu)
   > The tank chemicals have no page of their own.
53. A NAME cannot have two OTHERS in the same SLOT.   (nobody is in two places at once, and nothing is booked twice. The SLOT is a period, a day, a week, kept as a list of its own. The OTHERS belong to a NAME and to a SLOT, by shape 28; each is a list. Several kinds count together: two READINGS, VISITS or REPAIRS in the same SLOT. What is closed does not count. A list that belongs to both and is not named counts too, and the customer is asked; to say that it does not: A NAME may have several OTHERS in the same SLOT. The SLOT need not be a time: a place, a team or a tank will do)
   > An inspector cannot have two readings in the same tank.
54. In a new NAME the X of the OTHER must be WORD when the Y of the OTHER2 is WORD.   (a rule with a condition. Each OTHER may be the new NAME itself. Also: must not be WORD, must be WORD or WORD, must be at least NUMBER, must be at most NUMBER; when it is not WORD, is over NUMBER, is under NUMBER. More than one condition: ... when the Y of the OTHER2 is WORD and the Z of the OTHER3 is WORD; then all of them must hold for the rule to be asked)
   > In a new reading the cost of the reading must be at most 50 when the progress of the reading is taken and the level of the tank is over 8500.
   > In a new reading the depth of the reading must be at most 50 when the level of the tank is over 8000.

H. Questions to the database. A view has a name, looks at the things of one list, and changes nothing. Say these after all lists. Never say how lists are joined: "the town of the customer" is enough, also from far away (from a reading to the tank to what the tank belongs to).

56. A view called VIEW is the NAMES where the X is WORD and the Y of the OTHER is over NUMBER.   (VIEW: a name of your own in lower case, such as "late readings". Every condition begins with "the" or with "it"; all of them must hold; without "where" it holds everything.
   the X is WORD / is not WORD / is WORD or WORD / is over, under, at least, at most NUMBER / is at least the Y of the OTHER / contains WORDS / begins with WORDS / is empty / is not empty.
   A date: is today / is before today / is in the last NUMBER days / is in the next NUMBER days / is after 2027-01-31.
   What belongs to it: it has no NAMES / it has at least NUMBER NAMES / it has fewer than NUMBER NAMES. It is open / it is closed.
   A value that the reader of the page gives: the X is the asked WORD, the X is at least the asked WORD; left open it limits nothing.
   Either one condition or another: that is two views. A view can be used like a list after it was said: "is the late readings where ...", "it has no late readings"; its conditions count then, and not its order or its first NUMBER.)
   > A view called deep readings is the readings where the depth is over 5 and the state of the tank is open.
   > A view called quiet tanks is the tanks where it has no deep readings.
   > A view called readings of a tank is the readings where the label of the tank contains the asked words.
57. The view VIEW shows the X, the Y of the OTHER and the Z of the OTHER2.
   > The view deep readings shows the label of the tank, the depth and the full name of the inspector.
58. The view VIEW is in the order of the X, the highest first.   (or without the last words: the lowest first, the oldest first, from a to z)
   > The view deep readings is in the order of the depth, the highest first.
59. The view VIEW shows the first NUMBER.
   > The view deep readings shows the first 20.
60. The view VIEW has one line for each OTHER.   (also: for each X; for each month of the DATE. Then it shows: how many, the total of the X, the average of the X, the highest X, the lowest X, and what is the same for the whole line)
   > A view called work by inspector is the readings.
   > The view work by inspector has one line for each inspector.
   > The view work by inspector shows the full name of the inspector, how many, the total of the depth and the average of the depth.
   > The view work by inspector is in the order of the total of the depth, the highest first.
61. Only the ROLE can see the view VIEW.   (when the app has a log on. People who see only their own things see no view)
   > Only the manager can see the view work by inspector.

I. What the language cannot say. Look through the shapes first: often a wish can be said after all. Many things in one thing is shape 27. A total is shape 33. What a cancelled thing puts back is shape 31. Who may not have a new one is shape 29. What may not be done any more is shape 10. A reminder after some days is shape 34. Who may see or do something is part E. Two at the same time, a double booking, is shape 53. Two values that must fit each other, such as a room and a group, is shape 29. A rule that holds only in some cases is shape 54. A question over several lists, a top ten, who has none of something, a total for each month: part H. Something that needs judgement of a text, tax, customs or a complaint is part F. What nobody should press is part G. The pages fit a phone and a desk by themselves: that is no wish to list here. Say one wish in a line, and only what the customer asked for.

55. I cannot say: ANYTHING, IN YOUR OWN WORDS.
   > I cannot say: the engineer is paid for each reading.

THE CUSTOMER

This is what the customer wrote.

"ok so I make candles and soap in my kitchen and sell them on instagram and at the saturday market and honestly its chaos. people dm me, I write it on the back of my hand, then I sell the last lavender one twice. I want a proper little shop thing. can you just make it??

so like. my stuff: theres a name, a bit of blurb about it, what it costs, how many I've got left. its either a candle a soap or a gift set. some things I make but don't want up yet, I want to get them ready and then put them out, and take them down again when I'm sick of making them. oh and if I'm down to my last few it should shout at me, under 5 say. and obviously it can NOT let someone buy more than I've got. when I make a new batch I just want to say I made 20 and it adds them on.

I need to fix prices sometimes. don't delete old stuff tho, if I stop making something I still need to know who bought it, just get it off the page. people should be able to search by name, and it would be nice to see just the soaps or just the candles.

then customers, name, email, where to send it. mostly its the same 30 people lol. 

orders. someone puts a few things in, different amounts of each, then they order it, then they pay, then I post it. dont let me post it if they havent paid!! I did that twice in december. they can change their mind until its posted, after that no. I need the total for each order bc I do it on my phone calculator now. and what I charged at the time, cos the price of wax keeps going up and then I change the price and the old orders should stay what they were. newest orders at the top and when they came in.

if they've ordered and its been like 3 days since and I havent sorted it I want a nudge. and ping me when an order comes in. 

theres one guy who keeps ordering and never pays, I want to be able to block him so he cant order. 

customers should log in and only see their own orders, and only me can change prices and stuff obviously. card payments, apple pay whatever. needs to look nice on a phone bc thats all anyone uses. pictures of the candles. maybe a discount code for xmas? my sister says I need vat but I dont think I do

can it say something cute when an order goes in

call it wickandwash"

YOUR ANSWER

Write the essay. Put the whole of it in one Markdown code block, so that it can be copied without change. Write nothing outside the block. Do not use any tool.
