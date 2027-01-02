# Boston Crab (oorexx_slam_bostoncrab v0.121): the SLAM reader

<!-- presubmit-gate -->
Body Slam blast radius for v0.121 (tools/presubmit_gate.rex; against oorexx_slam_bostoncrab_v0.115):
- Lexicon (reader.cls, 0.91 -> 0.121): DEFINITE 24 files, POSSIBLE 99; outside Boston Crab: oorexx_slam_topic_follower_v0.1-dev7/tests, oorexx_slam_topic_follower_v0.1-dev6/tests, oorexx_slam_topic_follower_v0.1-dev5/tests, oorexx_slam_knowledge_field_v0.1-dev3/tests, oorexx_slam_knowledge_field_v0.1-dev4/tests, oorexx_slam_knowledge_field_v0.1-dev5/tests, oorexx_slam_knowledge_field_v0.1-dev3, oorexx_slam_knowledge_field_v0.1-dev4, oorexx_slam_knowledge_field_v0.1-dev5, oorexx_slam_phonom_v0.1-dev10/tests, oorexx_slam_phonom_v0.1-dev8/tests, oorexx_slam_phonom_v0.1-dev9/tests, oorexx_slam_spear_v0.1-dev14/tests, oorexx_slam_spear_v0.1-dev15/tests, oorexx_slam_topic_follower_v0.1-dev5/tools, oorexx_slam_topic_follower_v0.1-dev6, oorexx_slam_topic_follower_v0.1-dev6/tools, oorexx_slam_topic_follower_v0.1-dev7, oorexx_slam_topic_follower_v0.1-dev7/tools, oorexx_text_extender_v0.1-dev2/src, oorexx_text_extender_v0.1-dev3/src, oorexx_text_extender_v0.1-dev4/src
- Reader (reader.cls, 0.115 -> 0.121): DEFINITE 29 files, POSSIBLE 104; outside Boston Crab: pattern_slam_geometry_v0.1-dev22, oorexx_oodialog_java_v0.1-dev31/oodialog-wasm, oorexx_oodialog_java_v0.1-dev32/oodialog-wasm, oorexx_oodialog_java_v0.1-dev33/oodialog-wasm, oorexx_slam_topic_follower_v0.1-dev7/tests, oorexx_slam_topic_follower_v0.1-dev6/tests, oorexx_slam_topic_follower_v0.1-dev5/tests, oorexx_slam_knowledge_field_v0.1-dev3/tests, oorexx_slam_knowledge_field_v0.1-dev4/tests, oorexx_slam_knowledge_field_v0.1-dev5/tests, oorexx_slam_knowledge_field_v0.1-dev3, oorexx_slam_knowledge_field_v0.1-dev4, oorexx_slam_knowledge_field_v0.1-dev5, oorexx_slam_phonom_v0.1-dev10/tests, oorexx_slam_phonom_v0.1-dev8/tests, oorexx_slam_phonom_v0.1-dev9/tests, oorexx_slam_spear_v0.1-dev14/tests, oorexx_slam_spear_v0.1-dev15/tests, oorexx_slam_topic_follower_v0.1-dev5/tools, oorexx_slam_topic_follower_v0.1-dev6, oorexx_slam_topic_follower_v0.1-dev6/tools, oorexx_slam_topic_follower_v0.1-dev7, oorexx_slam_topic_follower_v0.1-dev7/tools, oorexx_text_extender_v0.1-dev2/src, oorexx_text_extender_v0.1-dev3/src, oorexx_text_extender_v0.1-dev4/src
- Realiser (realiser.cls, 0.115 -> 0.119): DEFINITE 24 files, POSSIBLE 64; outside Boston Crab: oorexx_slam_knowledge_field_v0.1-dev3, oorexx_slam_knowledge_field_v0.1-dev3/tests, oorexx_slam_knowledge_field_v0.1-dev4, oorexx_slam_knowledge_field_v0.1-dev4/tests, oorexx_slam_knowledge_field_v0.1-dev5, oorexx_slam_knowledge_field_v0.1-dev5/tests, oorexx_slam_topic_follower_v0.1-dev6, oorexx_slam_topic_follower_v0.1-dev6/tests, oorexx_slam_topic_follower_v0.1-dev7, oorexx_slam_topic_follower_v0.1-dev7/tests
- StoryRules (story_rules.cls, 0.103 -> 0.119): DEFINITE 27 files, POSSIBLE 102; outside Boston Crab: oorexx_slam_topic_follower_v0.1-dev7/tests, oorexx_slam_topic_follower_v0.1-dev6/tests, oorexx_slam_topic_follower_v0.1-dev5/tests, oorexx_slam_knowledge_field_v0.1-dev3/tests, oorexx_slam_knowledge_field_v0.1-dev4/tests, oorexx_slam_knowledge_field_v0.1-dev5/tests, oorexx_slam_knowledge_field_v0.1-dev3, oorexx_slam_knowledge_field_v0.1-dev4, oorexx_slam_knowledge_field_v0.1-dev5, oorexx_slam_phonom_v0.1-dev10/tests, oorexx_slam_phonom_v0.1-dev8/tests, oorexx_slam_phonom_v0.1-dev9/tests, oorexx_slam_spear_v0.1-dev14/tests, oorexx_slam_spear_v0.1-dev15/tests, oorexx_slam_topic_follower_v0.1-dev5/tools, oorexx_slam_topic_follower_v0.1-dev6, oorexx_slam_topic_follower_v0.1-dev6/tools, oorexx_slam_topic_follower_v0.1-dev7, oorexx_slam_topic_follower_v0.1-dev7/tools, oorexx_text_extender_v0.1-dev2/src, oorexx_text_extender_v0.1-dev3/src, oorexx_text_extender_v0.1-dev4/src
- No hand-rolled crypto primitive.
<!-- /presubmit-gate -->

Architecture: Tom Dyer. Code: Claude (Opus 5.5); v0.28's reader changes and vocab_probe.rex: Meta Muse. This README: Claude (Opus 5.5).

Part of the SLAM family (Body Slam, Piledriver, Top Rope Slam, Moonsault, ...). Tom Dyer chose the name Boston Crab: it holds a story down until it either gives an answer it can support or taps out with CANNOT TELL.

The reader takes English in, reasons on concepts only, and says English again by translating the concept graph. It never predicts strings. It reads stories, weighs witness statements and records with Reasoned Thought, answers quiz questions without letting the last word win, and checks orders for references the recipient cannot resolve (the Light Brigade's "the guns").

Credits and sources:
- Stories: Gemini (stories 1 to 6 and 8, the acorns) and ChatGPT (story 7, "The Mystery of the Missing Nuts"), and Meta AI (story_mara, "Mara and the Five Stones"; story_barnaby and story_barnaby2, "Barnaby and the Three Tide Keys" and its v2), Gemini (story_barnaby3 and story_barnaby4, its v3 and v4), Grok (story_pippa, "Pippa and the Greenhouse Lanterns"; story_rosie, "Rosie and the Honey Shelves") and Claude (Opus 5.5) (story_access, the ACCESS rule's own case), supplied by Tom Dyer. The bank witness statements were supplied by Tom Dyer, and the arrest record was added at his request.
- Review and requirements: ChatGPT (v0.4 review). `contrib/chatgpt_sentence_structure/` is ChatGPT's hand-off.
- Terrain picture `orders/light_brigade/north_valley_terrain_gemini.png`: Gemini, prompted by Tom Dyer. It is a rendering, not survey data.
- Vocabulary: Open English WordNet 2025 (CC BY 4.0), read once into SQLite through the estate's Rexx/SQL backend (`DatabaseBackendSelector`, provider REXXSQL-SQLITE). `wordnet/*_wn.src` are imported from it. The database itself (33 MB) is not shipped; `wordnet/build_oewn.rex` and `wordnet/load_sql.rex` rebuild it from the OEWN JSON release.
- Reasoning: the estate's Reasoned Thought (`packages/oorexx_reasoned_thought_v0.1`).
- Historical texts: Raglan's fourth order at Balaklava (1854) is public domain. The Tenerife exchange is reduced to its two key lines.

Tools used: ooRexx 5.3 (Rexx/SQL backend for the WordNet import only). The package has no Python.

Run (with an animatedads/alchemy checkout):

```
export ALCHEMY_REPO_ROOT=/path/to/alchemy
```
```
sh tests/run_stories.sh
```
```
sh tests/run_scramble.sh
```
```
sh testimony_cases/run.sh
```
```
sh qa_cases/run.sh
```
```
sh orders/run.sh
```

New in v0.121 (Claude (Opus 5.6); architecture: Tom Dyer): how far, how late, and by when.

- "is six miles away", "is two miles from the house", "was an hour late", "three hours early": a measure of the subject (amount, counted, measure: far, late, early), as with "six feet tall". "lives five minutes from the school" had lived there for five minutes; it is unread.
- "must finish by Monday", "home by eight": not later than (rel-by-time, roles.time).
- "a pony called Star", "The cat is called Snow": a name that is a word too, where the text writes it with a capital.
- "Somebody took her bag. She told a policeman": the bag of the one who has a name, who is she. It was somebody's own bag, and somebody who told.
- The lists of given names of one gender now hold 229 men's and 372 women's.
- "look the same", "poured Tom a cup of tea", a puncture, a thorn.

New in v0.120 (Claude (Opus 5.6); architecture: Tom Dyer): 236 words of the house, the garden, the shop and the body.

- 942 everyday words were listed by hand and looked up; 255 had no reading as that part of speech. 236 of them are now imported, each in the sense chosen from its definition, and not always WordNet's first: a spade to dig with (the playing card is first), a slug in the garden (a bullet), a chemist's shop, a blind at the window, a bonnet on a car, to lick with the tongue (to beat), to cycle on a bicycle, to drown in water, cross as annoyed. Still without one: conductor, crisp, crossroads, exercise, frying, grill, hiccup, jigsaw, mole, saw, screwdriver and sweet as things; to dust, paddle, post, reverse and water as deeds; bruised and soaked as qualities.
- "At last it arrived" is the plane and not the magazine (`*needs-doer` lines: what can arrive). "Her son laughed. They were on her head" is her glasses; it had put Emma and her son there.

New in v0.119 (Claude (Opus 5.6); architecture: Tom Dyer): what "it" is, by what is done to it.

What decides between two things that agree with the pronoun, in this order; the others stay in `alsoFits`:

- The same deed, or the one it undoes (`*undoN` lines), in the last statements: "turned on the radio. The news was bad. She turned it off" is the radio (it was the news); "wanted to open the jar. The lid was too tight. She opened it" is the jar.
- What the deed needs (`*needs` lines): what is mended is a thing that was made, the boat and not the water. What is handed in or collected can be carried, the bag and not the station.
- What the text goes on calling it or him: "A policeman stopped him. He had to pay a fine" is the one who was stopped; "It uses a lot of oil. He washes it" is the car.
- A bird with a broken wing is put in the box, and not the wing. Nothing is put in a name. What is dead, hungry or asleep is alive or was. "It was very windy" is the weather.

Also:

- A story could stop with no reading: somebody buying or taking a thing that the text has told of as a kind only ("Olive's shop sells bread. People buy it"). Mended in story_rules.cls.
- "visits him on Sundays" is every Sunday; the next "he" had been a person called Sundays. "does not work on Mondays" keeps its not apart from every. "works every Tuesday" is when; it had worked Tuesdays. "He sent her flowers" sends them to her.
- "works as a cook", "put the kettle on", "went on reading" (had moved on to a reading), "older than mine", "too many", "gave some to", "gave it water", "in the end", a fine, a chat, a policeman. Said back: "did not tell anybody" (it was "not tell person").
- Senses: a lid is a cover (it was an eyelid); slipped on the ice is an accident (stealth); crashed the car; lit a candle; sunny, foggy and cloudy are weather.

New in v0.118 (Claude (Opus 5.6); architecture: Tom Dyer): more short stories; what goes off, and whose back.

- "The alarm went off", "The bomb went off" (sounded, 00308077-v), "The milk went off" (spoiled, 00210685-v), "The lights went out" (00353073-v): all four had moved away. Chosen by what it is that went (`+off*byN` and `+out*byN` lines in lexicon.src). "Kim went off to work" is unchanged. An alarm is the device; it was a fear.
- "Kim hurt her back" had hurt some woman, and back. The back is a part of the body; "sat at the back", "the back of the shop" is the far side; "called her back" is still her.
- "The dog found a dead fish. Ken told him to leave it" had told the fish: of two that are as likely to be him, the one who did the last deed. The other is in `alsoFits`.
- Said back right and read wrong before, found by printing the definitions: "feeds them every morning" had fed them mornings; "gave him the rest" gave him sleep (13833030-n, what is left); "does not see her husband much" saw no much; "the bread smelled good" had sniffed (02128137-v, gives off a smell); "went downstairs" had become downstairs.
- "He drank some coffee. At last it arrived": what was eaten up or drunk does nothing any more, so the plane arrived.
- "slept until nine", "open from nine to five", "ate it all", "had to buy another", "lives next door" (had lived a door), stung, women, a watch.

New in v0.117 (Claude (Opus 5.6); architecture: Tom Dyer): short stories of everyday life, read from end to end.

- Misread before: "cost a hundred pounds" was a pounds; "She gave one to Tom. She ate the other apple" ate the one she gave; "Tom heard a noise. It was only the cat" made the room a cat; "The doctor gave her some pills" gave away her pills; "She got a ladder" after a sentence about the cat was the cat, with Alice in reach; "They keep cows" after "Her parents have a farm" took Amy in.
- "another one", "a red one", "the other one", "the other", "wanted some": of the kind last handled (Reader~otherOne), and not of the place somebody went to. "Kim is the tall one" stays unread.
- "They got married" after "David asked Lucy to marry him": the two named people of the newest deed between two.
- Where the sentence just before was not read and brings in a thing of its own, "it" is unread too: "One of them had a dog. It sat under the seat" had seated the train.
- "It hurt a lot", "laughed a lot" had hurt and laughed a lot, a thing that the next "it" could be; it is how much. "They came home" after "the beds were hard" is the people. "at the heart of the city" is its middle, and not its organ.
- "It takes him an hour", "brought him books and fruit", "offered her his umbrella", "cut him a slice", downstairs, at last, at once, postman, glasses (to see with; counted or "of milk", to drink from), the police are they. A man has lost his hat, and not its hat.

New in v0.116 (Claude (Opus 5.6); architecture: Tom Dyer): who and what a pronoun means.

- "it" is what the last sentence was about, before the place or tool it only mentioned: "He left it on the seat. A boy found it" is the book (it was the seat); "Tom cut his finger with a knife. It bled" is the finger. For what is opened, closed, locked, filled, emptied or entered, the place comes first: "put the ball in the box. He closed it" is the box. The other candidates stay in `alsoFits`.
- 300 or so English given names of one gender (`namesOfMen`, `namesOfWomen` in reader.cls) say he or she when the text has not. Names of both (Sam, Chris) are not in the lists. "Kim phoned Tom. He did not answer" is Tom; a name the lists do not know stays a candidate as before.
- New role `except`: "Everyone left except Kim", "everyone but Kim", "apart from Kim".
- "neither smokes nor drinks", "both sang and danced", "not only sang but also danced", "Kim as well as Tom left", "Kim's brother's car", "has got a car".
- "the next day", "the following week", "the same day", "the other day" are when: "Kim ran away the next day" had run the day away. "two days later" is after two days.
- "runs as fast as Tom", "the oldest of the boys", "spent two hours reading", "was seen leaving the house", a knock, bled, apologised, "It cost Kim ten pounds".

New in v0.115 (Claude (Opus 5.6); architecture: Tom Dyer): went home, walks to work, the book is about dogs.

- "went home", "drove Kim home", "walked back home": home is where to (roles.to). It was the thing gone, or a quality of Kim. "left home" is unchanged, "stayed home" is at home, "walked home to the farm" has home as a direction (rel-home) and the farm as where to.
- "walks to work", "rode a bike to work", "came to work with Tom": to the place, workplace 04609402-n. It was in order to work. "wants to work" still is.
- "The book is about dogs" was a book that is dogs: about had been dropped before a plural.
- "carried the box upstairs" had carried an upstairs of the box kind; "found her way home" had found a home.
- The car crashed (01564601-v), the computer crashed (stopped operating, 00435872-v); "started the car" and "the car started" set going; "Prices rose" is an increase, the sun still moves up; a bike has pedals (bicycle); a team can win a match that is a contest.
- "mixed the flour and the water": the two together are things; the group was alive. "looked everywhere" is said back so.

New in v0.114 (Claude (Opus 5.6); architecture: Tom Dyer): what was done to it, and who waits.

- "The potatoes were peeled", "The plants were watered", "The man was taken to hospital", "The house was sold": what was done to them. WordNet has each of these words as a quality as well, and that had won: the potatoes were bare-assed, the plants moire, the man interpreted. 128 such words (first.src, rank 0). Words that do tell a state (broken, tired, hidden, filled, stopped) keep it.
- "ate fried fish", "two painted chairs": a participle before its noun needs no the.
- "tired of waiting", "good at swimming", "left without saying goodbye", "succeeded in opening the door": who does it is filled in; "thanked Tom for helping", "stopped Tom from leaving" are Tom's doing (`doerOfDeed`). "talked about leaving" still names nobody. Good at swimming is no longer where she is.
- "Kim hit the ball" does not put Kim on the ball. The nut that fell and hit the ground is on the ground.
- "turned the light on", "left the radio on": turn-on, switch-on, leave-on; "turned on the light" was turning, on top of it. "looked forward to the party", "turned into a frog", "hung up her coat" (was the telephone), "in love with".
- "runs faster than Tom", "sings better than Tom", "from 1990 to 1999", "left in May", "no longer works here", "any more", "the last of the cakes", "a red car and a blue one", "only opened the door", "gave the dog some meat" are read.

New in v0.113 (Claude (Opus 5.6); architecture: Tom Dyer): three doings in a sentence, read and cut as past, cannot, walked in.

- "Kim opened the door, walked in and sat down", "ate, drank and slept": each doing is told. "The old man sat on the bench and read a newspaper" keeps its man.
- "The boy read a book", "The girl cut the cake", "sat down and read": verbs whose past is their plain form (read, cut, cost, spread, burst, bet, let, shut, split, cast, quit) had only the plain form.
- "cannot" is can not. "walked in", "came in fast", "We went in together": in as a direction (rel-inward). None of these was read.
- "let the boys go", "saw the boys leave" are what the boys did; they were a go and a leave of boys.
- "asked Tom not to leave", "decided not to go", "told Tom to be quiet".
- "All cats are black" is said back so; it was "Every cat are black". "their" for several owners; it was "its".
- "Anyone can swim", "can do anything", "someone else", "twice a week" (passed over), "It was noon", "It is ten o'clock", "fifty pence", "tea but not coffee", "will be here tomorrow".

New in v0.112 (Claude (Opus 5.6); architecture: Tom Dyer): about to leave, a cake to eat, by bus, my leg hurts.

- "was about to leave", "was going to buy a car": not told to have happened (modalWord "was about to", "was going to").
- "There is a cake to eat", "a book to read": for eating, for reading (role purpose); a book was at a read. "There is nothing to eat", "not enough milk", "not many boys", "Kim has something to say", "told everyone", "The others left" are read.
- "It is true that Kim came", "It was nice that ...": what is true is content, and it is nothing the text has named. "To swim is easy" is "It is easy to swim".
- "goes to work by bus", "came by car" is roles.instrument with rel-means; "sat by the car" is still near it.
- alone and together are said back; they were only in companyOf, and the first was listed as lost. "told Tom to go alone" is Tom's going. "was alone" is read. "let Tom go" is not said "allowed Tom go"; "cut herself" keeps herself; "both boys" and "even Kim" keep their place.
- "will rent a car" was to rip it: the plain forms of rent, feed, clean, cool and last were hidden by another word. To rent is to have on hire, 02466042-v. "needs help" was helping, inevitably.
- "My leg hurts" is where the pain is (02126629-v); "answered the phone" is 00721514-v.
- `wn=also` on a line of `lexicon.src`: one more reading, and WordNet's own stay. Without it the next import would have lost the adjectives opposite, round and above to v0.111's prepositions.

New in v0.111 (Claude (Opus 5.6); architecture: Tom Dyer): "The dog barks.", so, whose, here, each other.

- "The dog barks.", "The phone rings.", "The roof leaks.", "Dogs bark.": a last word that is a noun too is the verb when what stands before it can do it (classes *ends-doing, *own-thing, *a-stuff). "The release notes.", "The tea leaves." and "The dog tags." stay headings.
- "Kim fell, so she cried" and "was so tired that she slept" are read as because; both halves must read whole by themselves.
- Clauses read in other words (`otherWords` in reader.cls): "The book is Kim's" and "is mine" (owning), "had to leave" (must, modalWord "had to"), "old enough to vote", "neither Kim nor Tom", "none of the boys", "ate none of the cakes" (the same with not), "either Kim or Tom", "love each other" (new optional field eachOther), "There is a shop here", "There used to be a shop".
- "slept here", "put the book here" is where; here was what was slept. "was told that Tom had left" is read.
- "too tired to work", "ready to leave": the one who is so does it (class *ready-to). "easy to please" still names nobody.
- "is next to the plate" is where; it was "following". opposite, above, below, beneath, between, round, on top of, close to, far from are places.
- "takes two hours" needs the time; "the milk is gone" is used up, and was destroyed; "was built" and "was paid ten pounds" are done to it or him. "well paid" and "paid leave" are no longer read. somebody is someone, and was a name.
- "has lived here for ten years", "has been ill since Monday", "has been working since noon": it is still so. They were told as "lived", "was ill", "was working". perfect is true in reading.json, and the has is said back. since and despite (in spite of) are new roles.
- "It was Kim who broke the window", "What Kim wants is a car", "a friend of mine", "ran as fast as he could" (passed over), "only ate one cake", "was here on Monday" are read.
- `lexicon.src` had the two lines for beat after every line since v0.91, by a faulty edit of mine: 1906 lines. They are there once now. No reading changes by it.

New in v0.110 (Claude (Opus 5.6); architecture: Tom Dyer): our own concepts have WordNet ids, and the man with the hat.

- 137 concepts built by hand before WordNet was imported (dog, river, monday, see, eat, put, run, red, big ...) now carry their OEWN id in reading.json, and an ILI id where there is one. They had none. The senses were chosen by hand from the definitions: `wordnet/hand_ids.src`, added to `wn_map.words` by `wordnet/hand_ids.rex`. A concept of ours that covers several senses (be, have, do, call, ask, feel, look, hit, set, play ...) still has no id. Two concepts may now carry one id (put, and place's put~01496967-v); looking a concept up by id gives the one the import made.
- "the man with the hat", "the girl with the red coat": told as who had it, describing him. After a verb only for what is worn or a part of the body, with seeing, knowing, meeting, loving. "hit the man with the hat" is unchanged.
- "hit the ball with a bat" is the club; it was an animal for company. "left the door open" is leaving it so, not going away from it. "fell in love (with Tom)" is read.

New in v0.109 (Claude (Opus 5.6); architecture: Tom Dyer): more verbs by what they are done to.

- rang Tom (telephoned), charged the phone, ordered a pizza (asked for it), broke the news (told it), broke her arm, cut her finger, lost her temper, tasted the soup: each its own sense (`lexicon.src`, `wordnet/senses.src`; the glosses are checked by `tests/context_senses.txt`).
- "wanted the car to stop": the car stops (class *of-itself). "wants a book to read" is still the reader's.
- "went to bed" was going in order to furnish with a bed; bed is no longer a verb.
- "there were no cakes left" is read; left is listed in passedOver.

New in v0.108 (Claude (Opus 5.6); architecture: Tom Dyer): who is to do it, how long, and one verb in all its forms.

- "Kim wanted Tom to leave", "asked Tom to help", "told Tom to wait": Tom does it. Until v0.107 it was Kim. "wants a book to read" and "promised Tom to help" are still Kim's. In "stopped eating meat", "kept running" the doing is the doer's own.
- "Kim used to live in London" is living there, no longer so: `"formerly": true` in reading.json (optional, new), and nothing in the story world is changed by it. It was read as using something.
- "worked all night", "waited ten minutes", "left the door open all night", "worked every day": how long, or when. They were what was worked, waited or slept.
- Verbs of two words after to ("wanted to sit down", "to pick up the book"), with the word at the end ("put her coat on"), and got up, hung up the phone.
- "kept Tom waiting", "saw the boy fighting": what somebody is at. "as tall as Tom", "twice as tall as Tom" (times 1 and 2, with the scale).
- Importer: a form of a verb of the hand lexicon is that verb however it is made (`wordnet/wn_import.rex`). hid, hidden, seen, bit, wagged, running, putting, setting had concepts apart from hide, see, bite ... ; get and got are one. singing was singe.

New in v0.107 (Claude (Opus 5.6); architecture: Tom Dyer): keeping, leaving open, and the first two.

- keep, keeps and kept are one verb. keep was a concept of its own, apart from kept, so "Kim keeps a dog" and "Kim kept a dog" did not match. With a place told or asked for it is where a thing is put by ("kept the book on the shelf", "Where does Kim keep the milk?"); without one, of money, food, a letter or a made thing, it is not giving it up; of an animal, looking after it. `placed=CLASS` on a phrasal line asks for the place ("keep the missiles on the move" has none).
- "kept the door open", "left the gate open", "found the window broken", "kept Tom busy": the state is the result. They were read as a clearing (the open), or as the door opening. "kept quiet" and "stayed calm" are staying so, and "the shelves stood empty" is being so. open, quiet, empty, full, ready, calm and tidy are no longer nouns (`wordnet/first.src`), so "into the open" is unread.
- "the first two pages of the book", "the first of the apples" are read and said back so; they were unread. "the last of the cakes" may be one or more, and stays unread.
- "The turret was on the first 50 tanks" (story_typhoon) was unread and is read.
- "Kim stood by the door" is beside it: the class of verbs by is a place after named a concept of stand that was not this one.
- referee and umpire are words; "stopped the match" is the contest.

New in v0.106 (Claude (Sonnet 5.6); architecture: Tom Dyer): the first page of the book.

- A numbered thing with "of" is read: "the first page of the book", "the last day of the week". It is owned by what follows "of", and keeps its number as a quality, so the second page is never taken for the first. It was unread.

New in v0.105 (Claude (Sonnet 5.6); architecture: Tom Dyer): called off.

- "The match was cancelled" is the calling off of the contest. It was read as a quality ("off") of the kind of match you light. "Cancelled" is no longer imported as an adjective (`wordnet/first.src`, `cancelled|a|0`).

New in v0.104 (Claude (Sonnet 5.6); architecture: Tom Dyer): what breaks, who shouts, and a noun that is the subject.
- "The ball hit the window. It broke." breaks the window (was the ball): among what "it" could be, a thing of class `*fragile` comes first for breaking. "The dog bit the man. He shouted." is the man: a person comes first for shouting and whispering. The others stay in `alsoFits`.
- "The bill passed" is the law; "The match was postponed / ended" is the contest.
- Still open: "The match was cancelled" (read as a stick that is off), "the first letter of the word", "Kim kept the book on the shelf".

New in v0.103 (Claude (Sonnet 5.6); architecture: Tom Dyer): buying for another, and having a shower.
- "Kim bought Tom a book" leaves the book with Tom (was Kim): `rules.src` buy gives the thing to the recipient when there is one, and the buyer's count then does not change (`story_rules.cls`).
- "Kim has a shower" owns one; "Kim had a shower" and "has a shower every day" wash (`washed=past` on the `lexicon.src` line).
- Still open: "Kim kept the book on the shelf" is read as retaining it.

New in v0.102 (Claude (Sonnet 5.6); architecture: Tom Dyer): two pronoun rules.
- "Tom gave Ben a book. He thanked Tom." was read as Tom thanking himself. A subject pronoun is no longer the object named after it.
- "Tom thanked Ben because he had helped" now has Ben helping. After thank, praise, blame, punish, reward or pay, a "because" clause that tells a deed is about the one thanked. A state stays with the subject ("because he was grateful"), and the other person stays in `alsoFits`.
- Still open: "the dog bit the man. He shouted." (read as the dog), "the ball hit the window. It broke." (read as the ball), names have no gender in a bare cast.

New in v0.101 (Claude (Sonnet 5.6); architecture: Tom Dyer): nouns with two senses.
- The verb picks the sense: "Kim won / watched / lost the match" is the contest ("lit a match" stays the stick); "Kim walked / drove a long way" is distance ("a long way" elsewhere stays manner); "Parliament passed the bill" is the law ("paid the bill" stays money owed). `anydoer=yes` on a `lexicon.src` `as=` line lets a doer that is not alive do it.
- What is described picks the adjective: a ticket, meal or drink that is free costs nothing; a light colour is pale; a glass or a window that is clear lets light through.
- Still wrong or unread: "the first letter of the word", "starts with a letter" (read as the letter sent by post), "The match was cancelled" (lighter), "The bill passed" (money owed).

New in v0.100 (Claude (Sonnet 5.6); architecture: Tom Dyer): what is said again of another, and ages.
- Was unread, is read now: "So is Tom", "Tom is too", "Tom can too", "So can Tom", "Kim left, and so did Tom", "Kim is ten", "He is nine", "Tom turned twelve" (became 12 years old).
- How: the words after "is" or "can" in the sentence before are said again of the new subject (Reader~carried), only when that sentence was read whole, was not denied or supposed, and holds nothing that could be another's ("his job"). An age is a name, he or she, is / was / turned, and a whole number from 2 to 120 alone (Reader~aged).
- Two baselines change with this (tests money and given): "Li is 12." and "Kim is ten." were unread and are ages now. The module-version check compares versions part by part.
- Said back better: "Tom went to the park too" (was "went too to the park").
- Still unread: "Tom will too", "So am I", "The total is ten", "Kim is ten minutes late", "Is Kim ten?".
- Tests: prose has 6 new cases, 135 in all. The whole suite (tests/full_suite.sh) was run before this version was submitted: all 31 pass, grid-scenario on a second run by itself (it did not finish in time while the measurement ran beside it). Measurement on development text is as v0.99.

New in v0.99 (Claude (Sonnet 5.6); architecture: Tom Dyer): the passive.
- Was unread, is read now: "got caught", "got invited", "got stolen"; "Kim was asked a question"; "surprised by the news", "bitten by a dog", "cancelled by the rain". "Kim asked Tom a question" was unread too.
- Was a state (WordNet's adjective "missed", lost), is now the passive: "The bus was missed."
- Unchanged, and tested: "got married", "got tired", "got a letter", "asked the price", "was surprised", "was interested in the plan".
- How: got + a participle that is no adjective is the passive; a by-phrase of an event, a phenomenon, an animal or a message is who did it (`*byforce`); ask takes two objects.
- With a doer named, the passive is said back as active ("The news surprised Kim."), as before.
- Still unread: "Kim did not get caught", "was tired by noon". "The room was painted blue" is unread. "The shop was closed by the door" still reads the door as doer, as before.
- Tests: Autobuild now runs a selection of 17 of the 31 tests, about 5 minutes (v0.98's run took 28), as Tom Dyer's rule asks and lane clarify passed on (REQ-00018105). The whole suite is `sh tests/full_suite.sh <alchemy repository root>`; it was run in the workspace before this version was submitted: all 31 pass (the gate test after the gate was run again on the finished files).

New in v0.98 (Claude (Sonnet 5.6); architecture: Tom Dyer): more verb senses by what the verb is done to or said of.
- Was the first sense, is now: "got home", "got to the shop", "got to school" (arrive); "got the joke", "saw the point" (understand); "The plan worked" (have an effect); "worked the machine" (operate); "changed trains" (change from one line to another); "The price fell" (decrease); "fell ill", "The milk went bad" (become).
- Unchanged, and tested: "got a home", "got to Tom", "got to work", "got a letter", "Tom worked", "changed the train", "changed her mind", "Kim fell", "went to the shop", "understood that Tom left".
- How: `*to` lines (by where), `*byN` lines (by the doer, when nothing is done to), `bare=yes` (a thing told with no article) in senseByPatient.
- CONCEPT NAMES MOVED: the sense formerly named `understand` (00590283-v) is now `understand~00590283-v`; `understand` now names 00592510-v. Compare concepts by `oewn`.
- Still not done: "ran a bath", "played a card", "kept quiet", "lost weight" hold the first sense.

New in v0.97 (Claude (Fable 5.2)): two objects for twelve more verbs; "got tired"; "he" in testimony is not the speaker; 20 everyday words.
- MISREADING REMOVED: "Kim showed Tom the house." was read as "Kim showed Tom", the house dropped without a note (the name and "the" noun were taken as one, as in "Tom the baker"). show is now a verb with two objects, and with it buy, bring, offer, read, write, cook, find, make, leave, get and pass (class *ditrans): "left Tom a note", "bought Tom a book", "made Tom a cake", "passed Tom the salt", "got the dog a bone". All but show were unread before. For these twelve the one given to is alive or named (class *ditrans-living): "Kim made the room a mess" gives the room nothing and stays unread.
- MISREADING REMOVED, found by the change above: in testimony "he", "she" and "they" never mean the one speaking, who is "I" (Reader~pronoun, the voice). In story9, Noah says "Liam had shown me a silver gun that morning. He said he had bought it himself." Once the first sentence was read, "He" was taken as Noah. It is Liam. Before v0.97 both sentences were unread, so the fault did not show.
- "Kim got tired", "got lost", "got married", "The glass got broken", "got dressed" were unread: the word after "got" was taken as a second verb. After a verb that can mean become (a `*res` line: get, turn), a word that is an adjective too is the result. Held as `become` with the result, as "got angry" is from v0.96. "Kim got caught" is still unread (caught is no adjective).
- 20 everyday words were not in the vocabulary: bill, tyre, nap, cheque, cooker, toothbrush, mattress, socket, trousers, suitcase, tram, lorry, motorway, petrol, flu, bandage, christmas, mend, queue, litre (a check of 283 everyday words found them; wordnet/common_words.txt). bill is the statement of money owed and socket the electric one (wordnet/first.src). "took a nap" and "had a nap" are carried out, as a rest is.
- One concept name changed: bill~06548844-n (the draft statute) is gone as a name; the word bill is bill~06528946-n. Compare by `oewn`.
- Tests: prose has 4 new cases (two-objects, two-objects-not, done-to-result-got, done-to-new-words), 118 in all. Baseline: story9 gained three propositions (the two sentences above, now read); its findings are unchanged.
- Measured: treebank statements 302 of 700 read whole (301 in v0.96; one sentence with the new word bill), opened questions 79 of 189, SVAMP 501 of 665 sentences and 169 of 300 problems. No other say-back on the treebank changed.
- Known and not done: "Kim got caught", "Kim was asked a question", "Kim was surprised by the news", "The room was painted blue", "Kim turned ten", "Kim is ten", "Kim called the dog Rex" are unread. "got to the shop" and "got home" are held as coming into possession, not arriving. "Kim bought Tom a book" leaves the book with Kim (the rule for buy), which the text does not settle.

New in v0.96 (Claude (Fable 5.2)): nine more everyday verbs by what they are done to; a verb with a result is to become.
- A probe of 50 everyday sentences showed the first sense held where it plainly does not fit. These now have the sense that fits the thing (Reader~senseByPatient, lexicon.src `*objN` lines); the say-back keeps the writer's verb.

  | said | was held as | now | OEWN |
  |---|---|---|---|
  | got the bus | come into possession | reach in time | 02022224-v |
  | got a cold | come into possession | fall ill with | 00544096-v |
  | passed the exam | go across or through | get through a test | 02530710-v |
  | passed the salt | go across or through | hand over | 02235554-v |
  | passed the shop | go across or through | move past | 02055618-v |
  | kept a dog | cause to continue | look after | 02207710-v |
  | kept the book | cause to continue | retain | 02207166-v |
  | drew the curtains | make a drawing of | pull | 01450719-v |
  | drew a card | make a drawing of | take out | 01999243-v |
  | paid attention | give money | dedicate | 00734247-v |
  | paid Tom a visit | give money to Tom | convey | 01062366-v |
  | met the deadline | come together | satisfy | 01185870-v |
  | saw a doctor | perceive by sight | go to for professional help | 02493953-v |
  | set the table | put | make ready | 00407168-v |
  | set a record | put | establish as the highest level | 01064417-v |
  | set the alarm | put | set to a position | 00299337-v |

  Unchanged, and tested as such: "got a dog", "got a letter", "passed the bridge", "passed the ball to Tom", "drew a dog", "paid the doctor", "met Tom", "saw the doctor in the park", "set the book on the table".
- "Kim got angry" and "Kim turned red" were coming into possession and changing direction, with the adjective as a result. A verb with a result and nothing done to is now `become` (00149403-v), by `*res` lines for get and turn. "turned left" and "turned the key" are unchanged.
- No concept name moved in this import (eight senses added).
- Tests: prose has 3 new cases (done-to-everyday, done-to-everyday-not, done-to-result), 114 in all. tests/context_senses.txt pins twelve more lines. No story baseline changed.
- Measured, as v0.95: treebank statements 301 of 700 read whole, opened questions 79 of 189, SVAMP 501 of 665 sentences and 169 of 300 problems. No say-back on the treebank changed.
- Known and not done, from the same probe: "got home" (arrive), "got the joke" and "saw the point" (understand), "kept quiet", "ran a bath", "The plan worked", "worked the machine", "played a card", "changed trains" keep the first sense. "kept the book on the shelf" is held as retaining it. Unread: "Kim left Tom a note", "Kim called the dog Rex", "Kim turned ten", "Kim paid the bill", "Kim changed the tyre", "Kim got tired", "Kim got caught", "Kim was surprised by the news", "Kim was asked a question", "The room was painted blue". "The bus was missed" reads missed as a state (WordNet's adjective).

New in v0.95 (Claude (Fable 5.2)): the verb picks the noun's sense too; "So did Tom" and "Tom did not".
- "Kim took a shower" was Kim taking a plumbing fixture in the hand. A verb line in lexicon.src can now name the sense the NOUN becomes (`as=`, a class of one line), beside the sense of the verb (Reader~senseByPatient):

  | said | verb sense | noun sense |
  |---|---|---|
  | took / had a shower | carry out 02605633-v | the washing 00258447-n (was the fixture) |
  | took / had a break | carry out | a pause 01064921-n (was an interruption) |
  | took a deep breath, took / had a rest, had a bath | carry out | unchanged |
  | took a pill, took a drink | consume 01159300-v | unchanged |

  The noun is changed only where it is first told of, the doer is alive or a name, and the statement has no source or goal. So "Kim fixed the shower", "The house has a shower", "Kim has a shower in the house", "Kim took the pills from the box" and "Kim took a drink from the fridge" keep the first senses. "took a shower at the gym" is the washing. "Kim has a shower." with a living doer and nothing else is read as the washing: British habit, and a known risk.
- "So did Tom." is read as "Tom did too." and "Tom did not." / "Tom didn't." as the bare did, denied (Reader~narrate, asBefore). The terms are those of v0.94: "Kim went to the park. Tom did not." is "Tom did not go to the park", with `asBefore`; "Kim ate an apple. So did Tom." is UNREAD (whether the same thing is meant is not told); with nothing told before, unread. Only in a simple sentence: "Kim left but Tom did not." is unread as before. A first draft rewrote the whole compound sentence and read it as "Tom left"; the probe caught it before any test did, and it is now a prose case (who-did-alone).
- CONCEPT NAMES MOVED on import (two senses added: shower 2, break 5): the noun pause is now pause~15295994-n; the word break is `respite` (01064921-n) only where the verb picks it, otherwise `interruption` as before. Compare by `oewn`.
- Tests: prose has 4 new cases (done-to-noun, done-to-noun-not, who-did-not, who-did-alone), 111 in all; done-to-noun cases print the noun's concept as `thing`. tests/context_senses.txt pins five more lines. No story baseline changed.
- Measured, as v0.94: treebank statements 301 of 700 read whole, opened questions 79 of 189, SVAMP 501 of 665 sentences and 169 of 300 problems. No say-back on the treebank changed.
- Known and not done: "took a look" (the noun look has no sense of its own here), "took a nap" (nap is not in the vocabulary as a noun), "took a pill" keeps the noun's first sense (a thing shaped like a tablet) with the verb right, "So is Tom", "Tom is too", "Tom can too", "Kim left, and so did Tom", the passive without "by".

New in v0.94 (Claude (Fable 5.2)): who "it" is, what "did" stands for, and take and make by what they are done to.
- MISREADING REMOVED: "Kim gave the dog a bone. It ate it." was read as "The bone ate the dog." Eating, drinking, seeing, feeling, saying, thinking, biting, sleeping and knowing are done by the living (class *alive-does in lexicon.src). For such a deed a living thing comes first among the things "it" or "they" can be (Reader~pronoun). It is an order, not a ban: with no living thing in reach the old choice stands.
- NEW IN reading.json, on a proposition: `alsoFits`, a list of {"role", "word", "also": [entities]}. A pronoun is chosen by rule: the subject stays the subject, "it" is the thing just handled. The text does not always bear the rule out ("Kim met Mara. She left." may be Mara). Where a pronoun agrees with more than one thing, the others are now listed, nearest first, three at most. No `alsoFits` means the reader saw one candidate only. The choice itself is as in v0.93 except for the living-doer rule above. A name whose kind is not known (a place the text never calls a place) can be listed for "he" or "she": the reader does not know it is not a person.
- MISREADING REMOVED: "Kim left. Then Tom did." was held as "Tom did", a deed with nothing in it. A bare did, does or do with a doer now stands for the deed of the statement before (Reader~asBefore): "Tom then left", with `asBefore` naming that proposition. It is carried over only when that statement has no thing done to or given: "Kim went to the park. Tom did too." is the same park. "Kim ate an apple. Tom did too." is UNREAD and says why: whether the same apple is meant is not told. After a denied statement ("Kim did not run. Tom did.") it is unread too. "Tom did his homework" and "What did Kim do?" are as before. Not yet: "So did Tom", "Tom did not", "Tom is too", "Tom can too" (all unread, as before).
- take and make now have the sense that fits the thing, as the sixteen verbs of v0.93 (senseByPatient, lexicon.src `*objN` lines). The say-back keeps the writer's verb.

  | verb | done to | sense | OEWN |
  |---|---|---|---|
  | take | a photo, a picture | make a film or photograph of | 01004785-v |
  | take | medicine, a drug | consume | 01159300-v |
  | take | a walk, a bath, a trip, a test, a decision | carry out | 02605633-v |
  | make | the bed | put in order | 00276867-v |
  | make | a cake, dinner, tea, bread | prepare for eating | 01668067-v |
  | make | a table, 5 bracelets, a film | create or manufacture | 01624592-v |
  | make | money, ten dollars | earn | 02294200-v |

  Until v0.94 "took a walk" made Kim the holder of a walk, and "made nine shirts" was "engage in". A mistake, a decision, a noise, a friend and a plan keep make's first sense. "took the book", "took 3 apples from the basket" and "took Tom to the park" are unchanged.
- CONCEPT NAMES MOVED AGAIN on import (two senses added: take 1, make 27): the verb tidy is now `tidy` (was tidy~00276642-v) and the noun is tidy~04440211-n. Compare concepts by `oewn`, never by name, between versions.
- Tests: prose has 5 new cases (done-to-take, done-to-make, who-it, who-she, who-did), 107 in all, and now prints `alsoFits` and `asBefore`. tests/context_senses.txt pins the seven new senses by OEWN id. Baselines: 17 story readings changed by `alsoFits` only (checked by program: with the field taken out each equals its v0.93 baseline; 203 entries, a sample read). suppose and underway: "made nine shirts" is now 01624592-v.
- Measured, as v0.93: treebank statements 301 of 700 read whole, opened questions 79 of 189, SVAMP 501 of 665 sentences and 169 of 300 problems. No say-back on the treebank changed. The gain of this version is in what a read sentence is held to mean, which these counts do not see.
- Known and not done: "took a break", "took a shower", "took a deep breath", "took a drink" and "took a pill" are still taking in the hand (WordNet's first sense of shower is the fixture, of pill a thing shaped like one). "The bus was missed" reads missed as a state. The say-back of a carried-over deed puts "too" in the wrong place ("Tom went too to the park"). "Tom thanked Ben because he had helped" makes Tom the helper; `alsoFits` lists Ben. "The cat saw the box. It was big." keeps the cat; `alsoFits` lists the box.

New in v0.93 (Claude (Fable 5.2)): a verb's sense by what it is done to.
- Until v0.92 "caught the bus", "caught a cold" and "caught the ball" were one concept, and "took the bus" made Kim the holder of a bus. Sixteen verbs now have the sense that fits the thing (senseByPatient, when it is known what the thing is, so a pronoun works too: "Kim saw a bus. Kim caught it.").

  | verb | done to | sense |
  |---|---|---|
  | catch | a bus, a train, a plane | reach in time |
  | catch | a cold | be struck by |
  | miss | a person, an animal, a name | feel the lack of |
  | miss | a bus | fail to reach |
  | miss | a meeting, a party | fail to attend |
  | lose | a race, a game | fail to win |
  | spend | money | pay out |
  | break | a rule, a law, a promise | act against |
  | raise | a child | bring up |
  | raise | money | collect |
  | raise | a hand, a flag | lift |
  | fire | a person | dismiss |
  | shoot | a film, a photograph | film |
  | take | a bus | travel by |
  | save | a person | save from harm |
  | save | money | put by |
  | paint | a door, a wall, a chair | put paint on |
  | serve | a person | help to food |
  | run | a shop, a company | direct |
  | play | a piano | play on an instrument (our own concept, play-music) |
  | hold, have, give, throw | a meeting, a party | organise (one concept for the four) |
  | have | breakfast, lunch, a meal | consume |
  | have | a cold | be ill with (our own concept, have-illness) |

- A rule, one line each in lexicon.src (^first+*objN, on=CLASS), and no guess: "caught a fish", "missed the ball", "had 12 pizzas", "had an apple" keep the first sense. Only a meal is consumed by "have": in a sum, "Tom had 5 apples" is what he holds.
- FIRST SENSES CORRECTED (wordnet/first.src): catch was "come upon by accident" and is "take hold of"; lose was "fail to keep a state" and is "no longer have"; book was "engage for a performance" and is "reserve"; serve was "serve a purpose" and is "provide, as food".
- The words said back are those of the text ("Kim runs a shop", not "operates"): the realiser says the verb read, and the sense is in `event`. Chosen senses are in `senses` (`chosen`, `first`), as for the adjectives of v0.92.
- CONCEPT NAMES MOVED in this import, the OEWN ids did not: use~01161188-v is now use (and the noun is use~00948944-n); fail, board, miss, rescue, reserve, disrespect and rear changed in the same way. Compare by `oewn`, never by name, between versions. One line of lexicon.src named a concept that moved; the compile stopped on it.
- rules.src: the senses that part with a thing have the rule by their own names (lose a thing, spend money). "took the bus" no longer makes Kim hold the bus, and "held a meeting" no longer the meeting.
- tests/context_senses.txt pins the verb senses by OEWN id and checks that each has its line.
- Development: the same as v0.92, and no sentence is said back differently: UD_English-EWT statements 301 of 700, the 189 opened questions 79, SVAMP 501 of 665 sentences and 169 of 300 problems. No figure on unseen sentences for this version.
- tests/check_prose.sh: 102 cases. The gate's estate database is the one made for v0.92 (844 packages).
- Not yet: the passive ("the bus was missed"), "took a photo", "took medicine", "made a cake" (make is "engage in"), nouns ("a letter" of the alphabet), "light colour".

New in v0.92 (Claude (Fable 5.2)): the sense by what it is said of, and what is compared.
- A LOSS IN EVERY VERSION BEFORE THIS ONE: "Kim is taller than Tom" and "Kim is older than Tom" were one and the same reading: `compare` more, `than` Tom. What was compared was only in the say-back. A proposition with a comparative now has `scale`, the concept of its adjective: taller has tall, older old, shorter short. `compare` still says which way the measure goes (shorter and younger: fewer). No `scale` for more, less, fewer, farther, further.
- Ten adjectives with two everyday senses now have the sense that fits what they are said of. Until v0.91 a long road was long in time and a hard chair was difficult.

  | word | first sense, as before | chosen sense | when it is said of |
  |---|---|---|---|
  | long, short | in time | in space | a made or natural thing, a plant, a river, a rock; not a book, film or story |
  | short | in time | of low stature | a person or an animal |
  | hard | difficult | resisting pressure | a made or natural thing, a solid, a material; not a book, film or story |
  | old | having lived long | not new | a made thing, a place, an abstraction, matter |
  | deep | affecting one deeply | far down | water, a hole, a well |
  | low | of small degree | of small height | as for long |
  | light | of little weight | with much light | a room, the sky |
  | thin | of small extent between surfaces | lacking flesh | a person or an animal |
  | bright | giving light | clever | a person or an animal |
  | clear | plain to the mind | letting light through | water, a fluid, ice |

- It is a rule, one line a sense in wordnet/senses.src (of=CLASS, not=CLASS) with the classes in lexicon.src, and no guess: where the thing is of no known kind, or of a kind not listed, the first sense stays. A name is a living being: "Kim is short" is stature, "Kim is bright" is clever, and a place given as a name in the cast gets the same. "The house is light" keeps weight. Where the adjective has more to say, that decides and the first sense stays: "short of money", "hard to move". "Who is short?" has the first sense, because nobody holds it yet.
- For that last case the reading has `senses` at the top: each sense chosen in this reading with the first sense of its word (`chosen`, `first`). To match a question against what is held, treat the two as one word.
- It works before a noun ("a long road"), after be ("the road is long", "is not long", "Is the road long?"), with a pronoun ("It was long", once it is known what it is) in `scale` ("longer than the river") and in `measure` ("two feet long", "ten feet deep").
- tests/context_senses.txt pins the eleven senses by OEWN id, checked by tests/check_wn_map.sh.
- The adverb "hard" has the concept name hard~00091820-r now; the name hard is the adjective that resists pressure.
- Development: the same as v0.91, since no sentence is read or said differently: UD_English-EWT statements 301 of 700, the 189 opened questions 79, SVAMP 501 of 665 sentences and 169 of 300 problems. What changed is inside the readings. No figure on unseen sentences for this version.
- tests/check_prose.sh: 99 cases. The gate's estate database was made again for this version: 844 of the 1,970 packages, chosen as for v0.89.
- Not yet: a verb's sense by what it is done to ("caught a cold", "caught the bus"), nouns ("a letter" of the alphabet), "light colour", "free ticket".

New in v0.91 (Claude (Opus 5.6)): the senses behind the words.
- The concepts of 530 common nouns and adjectives were read through, one by one with their glosses. 42 had a sense nobody means in everyday text, because WordNet lists it first: a queen was a bee, a cake a block of soap, a plant a factory, a table rows of data, a band an unofficial association, a tap a sound, odd not divisible by two, poor to be pitied, clever shrewd. They are in wordnet/first.src with the everyday sense. The words said back were right all along, so no comparison of text could show it. IF YOU KEPT CONCEPT NAMES OR OEWN IDS from an older reading, read the text again.
- tests/everyday_senses.txt pins 65 senses by OEWN id, checked by tests/check_wn_map.sh. Why: a first draft of this version looked glosses up by word and rank, which counts capitals differently, and made doctor, sister, ice and seal wrong that had been right. The test of v0.85 for ice and doctor stopped it.
- Words with two everyday senses keep the one they had, right or wrong for your sentence: long and short (time), hard (difficult), light, place, chest, letter, figure, and others. The reader does not choose a sense by context. One exception: "six feet tall" counts `foot-long`, not the end of a leg. "walked ten feet" is still the leg's.
- Phrasal verbs that need what suits them: "looked up the word" (look-up), not "looked up the hill"; "ran into Tom" (run-into), not "into the house"; "ran out of milk" (run-out-of), not "out of the house"; "gave in", "carried on", "went on", "held on", "dropped in" at the end of a clause. In lexicon.src: on=CLASS, bare=yes, end=yes.
- A verb with another sense when something is done to it: "grew tomatoes" (grow-crop), "grew tired", "the tree grew" (grow-bigger) are three; "returned the book" is give-back.
- "Kim told Tom the door was open" was "told that Tom was open", and "Kim told Tom Mara left" was about one Tom Mara. Both are what she told Tom.
- Read now: "told Tom a story", "owes Tom ten dollars". "Kim beat Tom" was "beats".
- Development: UD_English-EWT statements 301 of 700 (v0.90: 300), the 189 opened questions 79 (79), SVAMP 501 of 665 sentences and 169 of 300 problems (the same). None lost. No figure on unseen sentences for this version.
- tests/check_prose.sh: 96 cases. The gate's estate database is the one of v0.89 (814 packages).

New in v0.90 (Claude (Opus 5.6)): misreadings, looked for on purpose.
- About 450 sentences were written to catch the reader out and compared word for word with what it said back; then the concepts behind the sentences that came back right. Everything below was wrong in v0.89 and before, and was told without a warning. Readings you kept of such sentences are to be made again.
- TOLD THE WRONG WAY ROUND, unread now with the word as the reason: "Everyone but Kim left" said that Kim left. "No dogs or cats slept" said that dogs or cats slept. "Kim has yet to leave" was "has to leave yet". "Kim sang as Tom cooked" was "sang that Tom cooked". "Kim is a former cook" made Kim "the cook". Also "almost everyone", "no more keys", "ten minutes later" (was "later for ten minutes").
- TOLD AS DONE: "Kim almost ate the bread", "Kim hardly slept". They are `supposed` now, with `notQuite`: almost, nearly, hardly, barely, scarcely. "Kim does not always eat bread" was that she does not eat bread; it is `supposed`, `notQuite` "not always".
- TOLD BY THE WRITER: "Kim left, Tom said" is now what Tom said ("Tom said that Kim left").
- "by" was always near. It is `rel-by`, a kind of `rel-near`, where something is, stands, goes or is put ("sat by the river"). "held the dog by the ear", "won by two points", "fine by me" are unread. "beside", "among" and "within" are said back as written (`rel-beside`, `rel-among`: near; `rel-within`: in).
- PHRASAL VERBS: "gave up smoking" was to give, upwards; "looked after Tom" was a time. 39 of them are concepts of their own (give-up, call-off, put-off, look-after, pass-away, break-down ...), one line each in lexicon.src. The say-back looked right before, so it did not show. "looked up the word", "ran into Tom", "gave in" and "kicked the bucket" are still read word by word.
- SENSES: "broke the window" was to interrupt, "invited" to make likelier, "lent" to bestow a quality, "cried" to shout, "hurt" to ache, "marked" to tag, "declined" to get worse, "took" to carry out. Nine verbs in wordnet/first.src have the everyday sense now. "Fire!" Kim cried is still a shout. "grew tomatoes" is still wrong (to become).
- "a letter for Kim", "changes to the list" after "there is": the role is `for` or `to`; it was where the thing is. "another question" has `another`. "Only Kim ..." is said back with its only.
- `via` of the role `like` was the string "rel-like" in v0.89, written in the code; it is {"concept": "rel-like"} now, from the lexicon.
- Development: UD_English-EWT statements 300 of 700 (v0.89: 303). The three that went were misreadings: "ok by me", "by the throat", and half a sentence. The 189 opened questions 79 (79), SVAMP 501 of 665 sentences and 169 of 300 problems (the same). No figure on unseen sentences for this version. The treebank check compares nouns, verbs and adjectives, so it showed none of this.
- tests/check_prose.sh: 93 cases. The gate's estate database is the one of v0.89 (814 packages).

New in v0.89 (Claude (Opus 5.6)): like, years and dates, because of.
- A MISREADING IN EVERY VERSION BEFORE THIS ONE: "Kim is like Tom" was read as "Kim is Tom", one person. "Mara sings like Tom" was "Mara sings Tom", "Kim looks like Mara" was "Kim looks Mara", "Kim walked home like Tom" was "Kim walked Tom". Before a name, "like" was taken for an adjective of the name and dropped, with nothing said about it. If you kept a reading of a text with "like" before a name, read the text again.
- Now the role `like`: "Kim is like Tom", "looks like", "sings like", "tastes like an apple". Kim and Tom stay two. The dog of "ran like a dog" is `hypothetical`: it is not in the world, and "it" never finds it.
- Not read, and it says so: "feels like a pizza" (can be a wish), "looks like she is tired", "ate nuts like acorns" and "things like bones" (open who is like what), "Kim, like Tom, left", "nothing like it".
- Years, months and days: "in 1950", "in May 1950", "on 5 May 1950", "on May 5, 1950", "before 1950". The role is `time` (or before, after, until), and the thing is a year, a month or a day with its name. "May 1950" was a living being that Kim was at. "read 1950 books" is a number, as before.
- "The way Tom sings is strange" and "The day Tom left was hot" are unread. The first was told as "Tom sings a way".
- "because of the rain" (role `because`), "instead of a cake" (`instead`, and that cake is hypothetical), "in front of the house" (`at`).
- "What do you think of Kim?".
- Development: UD_English-EWT statements 303 of 700 (v0.88: 302), the 189 opened questions 79 (78), SVAMP 501 of 665 sentences and 169 of 300 problems (the same). None lost. No figure on unseen sentences for this version.
- tests/check_prose.sh: 87 cases.
- The gate's estate database for this version covers 814 of the 1,847 packages: all that mention Boston Crab or require one of its three changed files, and the newest version of every other family. Body Slam holds the whole estate in memory, and on the full set it ran out at 6 GB on 29 December.
- Not yet: "Kim ate what Tom made", "the way Tom sings", "from 1950 to 1960", "since 1950".

New in v0.88 (Claude (Opus 5.6)): been to, happier, the house where, and everyday words.
- "Kim has been to Paris", "Tom has never been to London", "Have you been to the shop?". Read as go, with `been` true: she was there, and nobody says she is there now, so she is not put there.
- "Kim is happier", "Do you feel safer?", "Tom is safer than Kim": `more`, as for "more careful". The word is said back as written.
- "The house where Tom lived was old": "Tom lived in a house. The house was old.", the first with `describes`. Also "the day when Mara left". A misreading goes with it: "Kim remembers the day when Tom left" was "When Tom left, Kim remembers the day".
- "Kim found out who did it", "Kim wants to know who did it". "Kim was born in London".
- 500 everyday words. "sea", "rain", "bath", "actor", "dream", "foolish" and "untie" were not in the vocabulary: v0.79 left out words whose first WordNet sense is not the everyday one. The sense of each is chosen by hand in wordnet/first.src. Some plurals had the odd sense already ("aliens" were only foreigners) and are right now. 10,473 concepts.
- Two misreadings in published versions are unread now: "Dogs eat things like bones" was bones that are like and things; "trees drop seeds like acorns" would have been seeds of a drop of a tree. "Trees drop seeds" is read. "like" as a preposition is still to come.
- story2: "the way natural things like dead leaves ... break down" was read with the same fault and is unread now; the first half of its sentence is still read.
- Development: SVAMP 501 of 665 sentences (v0.87: 497), 169 of 300 problems (169). UD_English-EWT statements 302 of 700 (301), the 189 opened questions 78 (77). None lost. 500 more words gained one statement there: the limit in that text is sentence structure. No figure on unseen sentences for this version.
- tests/check_prose.sh: 81 cases.
- Not yet: "things like bones", "What do you think of Kim?", "in 1950", "Kim ate what Tom made" after to.

New in v0.87 (Claude (Opus 5.6)): questions inside a sentence, and phrases in the order of the text.
- "Kim knows where Tom is", "Do you know what time it is?", "Kim forgot how many keys there were", "Kim does not know how to swim", "That is what Kim said". The inner clause is `content`, `inside`, with `open` its question words ("how many keys") and `asksRole` the role that is missing. "Kim knows who ate the cake" does not say that Kim did.
- "Your trip to Paris was good", "The train to London was late": the to belongs to the subject; `toOf` says subject.
- The say-back gives phrases in the order of the text: "ran down the trunk to the lawn" was "ran to the lawn down the trunk", and "talked about painting the door at night" was "talked at night about painting the door". The reading is the same; many `said` lines change.
- "could have won", "should have been happy", "must have been sleeping" lost their have ("could win"). `perfect` is true for them.
- A thing met only inside such a clause with a modal ("how Liam could have robbed a bank") is not the bank of the story: "the bank" finds it only if there is no other, "it" never.
- A VERDICT CHANGES. testimony_cases/a, Liam at the supermarket: NO until v0.86, CANNOT TELL now. Emma's "He was standing next to me" was unread and is his alibi. testimony_cases/README.md has the reason.
- Development: UD_English-EWT statements 301 of 700 (v0.86: 298), none lost; the 189 questions opened in v0.86, 77 (75). SVAMP unchanged: 497 of 665 sentences, 169 of 300 problems. No figure on unseen sentences for this version. Still unopened: the other half of the questions, and the EWT test split.
- tests/check_prose.sh: 75 cases.
- The grid tests run on the grid chat's emulator dev68 with Queue Fabric dev13 (dev8 and dev9 with dev8 until v0.86). On dev8 grid-scenario could stop for good: a live promoted before its first commit sends its new backup a baseline at step 0, which the backup refuses. This chat reported that on 10 December, the emulator's dev22 fixed it, and this chat did not move until now. On a slow host it came up in every run (v0.86 too). grid/boston_baseline0.scn passes on dev68. No patched Queue Fabric is needed in the sandbox any more (`BOSTON_GRID_QF_SRC` is gone), and the tests no longer end MI processes by name.
- Not yet: "Kim has been to Paris"; "Kim found out who did it"; "the house where Tom lived"; "living in a house by the sea"; "Do you feel safer?".

New in v0.86 (Claude (Opus 5.6)): questions.
- A question is taken back to its statement with a gap ("What did Kim open?" is "Kim did open _"). The statement has to read whole, or the question is unread. Yes and no, who, whom, whose, what, which, where, when, why, how, how many, how much, how old; the asked thing as doer, as thing done to, or after a preposition ("What are you looking at?"); in the text and in speech. Before, "What did" and "Why did" were read and some others were said back wrongly ("How many do cakes do Kim eat?").
- reading.json: `act` ask, `asked` and `supposed` true, `asks` (whether, agent, thing, which, owner, place, time, purpose, manner, degree, count, amount), `asksRole` the role an answer fills, `asksOf` the noun ("which door"). A question tells nothing: it changes no count and no state. "Kim left?" is asked too; it was told as a fact.
- FIRST UNSEEN TEST OF QUESTIONS: 189 questions of 4 to 13 words from the UD_English-EWT train split, half of those there, never opened before. v0.85 read 9 whole, v0.86 read 66. By eye, five of the 66 were wrong or out of order. The two worst were corrected afterwards, and with other changes made after opening them the same set stands at 75; that second figure is development. The other half is still unopened.
- "It was cold outside", "The dog is inside", "Kim is okay", "The party is on Monday".
- Development on statements: 298 of 700 (v0.85: 294), none lost. SVAMP development unchanged: 497 of 665 sentences, 169 of 300 problems.
- tests/check_prose.sh: 71 cases.
- Not yet: phrases after an -ing word can come out in another order ("What do you say about painting at night?"); "Do you know where Kim is?"; "Kim has been to Paris"; "your trip to Paris was"; "Do you feel safer?"; no question is answered here, that is qa.rex.

New in v0.85 (Claude (Opus 5.6)): ordinary words have their ordinary meaning.
- WordNet's file sorts capitals first, and wordnet/load_sql.rex numbered the senses in file order. So "ice" was ICE, an internal-combustion engine, "bin" a bank identification number, "chin" a language, "mat" a teaching degree, "doctor" a Doctor of the Church, "justice" and "state" US departments, and the caterpillar of story5 a tractor. Ordinary spellings are now numbered first, then names and abbreviations. The hand rank of "bar" was carried over; the other hand ranks and all anchors point where they did.
- wordnet/first.src: 32 nouns whose first WordNet sense is a specialist's or slang: "whale" (a very large person), "shrimp" (a small person), "lettuce" (money), "brownie" (a fairy), "pass" (a base on balls), "return" (a tax form) and others.
- INTERFACE: the concept names and `oewn` ids of those words change (104 word entries; compare wordnet/lexicon_wn.src with v0.84). To rebuild the database, run load_sql.rex again.
- tests/check_wn_map.sh checks eleven of them, and fails on v0.84.
Wrong readings corrected:
- "Kim baked three cakes. Tom ate all three cakes" lost the cakes and reported a conflict, 3 against 0. The cakes are one group with a number.
- A thing the reader cannot find leaves the sentence unread. "Kim ate the last cake" was "Kim ate [someone]"; it now reads.
- "could" is said back "could" (`modalWord` in reading.json); it was "can".
- "All three of the", "all the" and "all of them" are said back.
New readings: "ate the best cake she had ever tasted", "lost the only key that Tom had"; "All three were good", "Kim liked all three".
- Development, 700 statements of the UD_English-EWT train split: 294 (v0.84: 295; the one gone was "ran [someone]"). SVAMP development unchanged: 497 of 665 sentences, 169 of 300 problems. These count sentences read, so they do not show the corrected meanings. No figure on unseen sentences; the EWT test split is still unopened.
- tests/check_prose.sh: 67 cases.
- Not yet: verbs and adjectives have not been gone through for specialist first senses; "the last man standing"; "Could Kim swim?"; "cold outside"; "her adorable town, Branford".

New in v0.84 (Claude (Opus 5.6)): a verb has one meaning in every form.
- For 44 everyday verbs (leave, hold, hear, tell, walk, open and others) the past came from the first stories and the other forms from WordNet, as two meanings. "Kim left" and "Kim did not leave" were two unrelated events: claim_diff.rex said OTHER_EVENT, and now says CHANGED polarity. The importer ties each verb with a `sayverb` line to that line's meaning (wordnet/wn_import.rex, wordnet/anchors.src). tests/claims has two such pairs.
- INTERFACE: the names of those meanings change in what is written out. For example fly~01944262-v, check~00663742-v, open~01348685-v, tell as state~01011267-v and hold as keep~02687605-v are now fly, check, open-act, tell and hold, and carry no `oewn` id, as their past forms never did. No other published package names the old ones.
- "leaves" is also what Kim does to the house; "did not hit", "will set", "squeak", "leap", "scamper", "twitch" and "chatter" read in the base form.
- Development, 700 statements of the UD_English-EWT train split: 291 in v0.83, 295 in v0.84, none lost. SVAMP development: 497 of 665 sentences and 169 of 300 problems in both. The last sample of v0.83, 327 statements, all opened before: 116 and 113; the three now unread were wrong readings. There is no figure on unseen sentences for this version: none are left in the train split at that length, and the test split has not been opened.
New readings:
- "It rained", "Kim will go unless it rains", "It was a hot day": "it" is the weather or the time, an entity with `demo` it, never taken for a thing of the text.
- "It was the best food I have ever had", "This is the note that Kim read": the clause is held as `content` with `which`, the role that is missing. Nobody is said to have had the best food. Only after is and was; "ate the best cake she had ever tasted" is unread, where it was "she tasted a best cake".
- "slept all day" (the whole day), "all four days", "at six", "at 5 pm", "that day", "This morning was hot", "It is Monday", "You are right", "a good cook", "That was good food".
Wrong readings corrected:
- "It was red" after a man and a key was "The man was red". Nobody is "it" now, nor is a day the text only mentions as when.
- "This is the food that Kim ate" was "The food is the food"; "It is the only key" lost its only; "This is the best ball" of a known ball lost its best.
- "Kim worked all morning" was every morning; "worked all four days" was a count conflict, 4 against 0.
- "This was good" was unread: "was" was taken for a word saying which good.
- tests/check_prose.sh: 62 cases.
- tests/check_grid_scenario.sh: the scenario may take 700 seconds (it was 400, and the first submission of v0.84 passed every check but did not finish in time), and a failure prints the last events of each job.
- Not yet: "ate the best cake she had ever tasted"; "all three of the cakes" says the cakes; "at five in the morning"; "cold outside"; "her adorable town, Branford"; "could" is said back "can".

New in v0.83 (Claude (Opus 5.6)): the words that were passed over are said back. Before, no new shape was added until every sentence already accepted had been checked for missing words.
- An adverb or a degree word was noted in `passedOver` and left out of what is said back: "They have gone too far" came back as "They went". It is now said in its place: beside the verb ("is still baking", "will not really eat"), before the adjective ("free and pretty good"), before a number or a phrase ("about 200 soldiers", "just before 3:00"), or at the end ("again"). `passedOver` still lists it: the reading gives such a word no meaning, so nothing is concluded from it. A way of starting ("However,") is listed and not said.
- In a noun phrase the degree is an attribute, {"degree": "very"}, before the one it belongs to. It never decides which thing is meant.
- Not seen before: the last 327 statements of the UD_English-EWT train split that had not been opened, run once on each version. Both read 116 whole (35 in 100). Readings with a word of the sentence missing from what is said back: 40 in v0.82, 20 in v0.83. By eye about 9 of the 116 were wrong; five of those shapes are since fixed or unread. No statement of that length in the train split is now unopened. The test split has not been opened.
- Development, 700 statements: 293 in v0.82, 291 in v0.83; the two now unread were said back with words missing. Readings with a word missing: 105 and 44. SVAMP development: 497 of 665 sentences and 169 of 300 problems in both, none lost.
New readings: "wants to be seen", "needs to be red and new"; "is red or blue" (`choice`); "no red dog ran"; "most of the dogs ran"; "there is still a dog".
Wrong readings corrected:
- "The object was red" was "I was red", and "the doctor" was the writer if the writer had said he was one. No description now stands for the writer or the reader, and "the object" is never a person.
- "Kim put down the book" was said "put the book"; "can be opened easily" lost its easily without a note.
- "They like to be handled" stopped the program (error 88).
- "We heard nothing" was said "did not heard"; "should have left" was said "should get"; "will not be late" was said "will be not late"; "did not feel sad" was said "feel not sad". Lines of kind sayverb in lexicon.src give a form that is said and never read.
- tests/check_prose.sh: 57 cases.
- Not yet: "the best food I have ever had"; "all three of the cakes" says the cakes; "her adorable town, Branford"; "unless it rains"; "could" is said back "can".

New in v0.82 (Claude (Opus 5.6)): "or", nobody and nothing, and what a sentence says of any time rather than of once. The count of what blocks the 434 development sentences v0.81 left unread was done again first: 36 lacked only a word, 255 were blocked by one phrase, and no one cause blocked more than 25.
- Not seen before, 400 more statements of 4 to 13 words from the UD_English-EWT train split, run once on each version: read whole 118 in v0.81 and 128 in v0.82 (32 in 100). By eye about 15 of the 128 were wrong or said less than the sentence. Most are now fixed or unread, so these sentences are now learnt from. The treebank's test split has not been opened.
- Development, 700 statements: 266 in v0.81, 293 in v0.82. Two that v0.81 read are now unread, because it had dropped part of them ("Here are the top ten most requested books" was "The top are here"). SVAMP development, 665 sentences: 493 and 497, none lost; whole problems 169 in both.
New readings:
- "Kim wants tea or milk", "Kim or Tom ran", "on the table or the chair": an entity with `members` and `choice`. The statement has `choice` and is supposed: which one is not told. Only in what is told; an order with "or" is unread as before.
- "Nobody ran", "Nothing happens", "No dog ran": the statement is not, with `none`. "Most dogs ran", "any dog would be the same", "every red dog" keep their word on the kind.
- "They stay here until they die", "She is friendly when we see her", "Please call Tom before you leave": `link` and `linked`. When neither clause is told as having happened, both are supposed. Although, though, until and whenever are new links.
- "The people at the bank were kind", "The books in the box are red", "The dogs living in the house ran": two statements about one thing, as with who and that.
- "is going to eat" is will eat; "Kim and Tom will be happy"; "has already eaten"; "make sure the bread is good"; "is the largest", "is the same", "was too much", "full of red cakes"; "proud of what we have done"; "Kim did it", an act not told.
Wrong readings corrected:
- "No dog ran" was "Dog ran", and "a sky with no lullaby" was with one. The no was lost.
- The WordNet import took "hoped" for hopped, "hated" for put a hat on, "rated" for the verb rat and "sites" for sits. The rule for verb endings now asks for the doubled letter (wordnet/wn_import.rex); about 30 words changed their verb.
- "Any dog" was whatever dogs there were; "I hope you read this" was "I hoped"; "a chance to send it" sent the chance; "a 10 gallon box" lost its 10; "every few days" was every day; "all red cakes" was all cakes; "The cake coming soon" had come.
- A phrase after an infinitive is said after it: "to put in her vase", not "in her vase to put".
- tests/check_prose.sh: 51 cases.
- Not yet: "X or Y" of two clauses or two adjectives; "most of the dogs"; "no red dog"; "unless it rains"; "the best food I have ever had"; "could" is said back "can".

New in v0.81 (Claude (Opus 5.6)): chosen by counting. For each of the 550 development sentences v0.80 left unread, the unknown words were replaced and then one phrase at a time was taken out, to see what alone kept it from being read. 30 lacked only a word, 210 were blocked by one phrase, 309 by more than one. The four shapes planned beforehand were not near the top; pronouns with nobody to refer to were.
- Not seen before, 400 other statements of 4 to 13 words from the UD_English-EWT train split, run once on each version: read whole 97 in v0.80 and 137 in v0.81 (34 in 100). Words were chosen from a general frequency list, not from this sample. By eye about 15 of the 137 were wrong or said less than the sentence ("then nothing happens" was "anything happens"; "probably" was dropped; "has ties" was "tied"; "all types of" lost its all). Most are now fixed or unread, so these sentences are now learnt from. The treebank's test split has not been opened.
- Development, 700 statements: 150 in v0.80, 266 in v0.81. SVAMP development, 665 sentences: 483 and 493; whole problems 167 and 169. No sentence read before is lost in either.
New readings:
- "He was drinking", "I love them": in a text that has brought in nobody the pronoun could mean, an entity with `unnamed` (he, she, it, they), of whom nothing else is known. If the text has somebody, or an unread sentence might, it resolves or stays unread as before.
- "asked if the dog was red", "I do not know when Tom left", "tell me what you think": the clause has `open` (if, whether, what, how, why, when, where). It is never told as so. In testimony it stays unread.
- "Please call Tom", "Let me know if ...", "Attached is my book", "Here it is": a request has `asked` and is supposed, not done.
- "less expensive than the hat", "more careful than Tom" (`more`; it does not say that either is careful); "too many dogs", "a lot of money"; "my first book", "the revised cake", "my only friend", "a 2-year-old dog"; "worth a look"; "feels soft", "sounds sad"; "everyone".
- Perhaps, maybe, probably, reportedly and their like: `hedge`, and the statement is supposed, not told. Before v0.81 the word was passed over and the statement told as so.
- 1,000 more words from WordNet, 10,200 concepts in all. They are the ordinary words missing from the 7,000 most frequent of wordfreq (Robyn Speer), less names, abbreviations and words whose first WordNet sense is not the common one.
Wrong readings corrected:
- "Kim knows that Sal was seen" had Kim seeing Sal. Nobody is said to have done it (since v0.79).
- Words left unread in a clause inside a sentence did not leave the sentence unread: "seems to know that they are food" was "seems to know that".
- "Most dogs ran" was "Dogs ran". It is unread, as is "nothing happens" and "ate much more".
- "a man to help us" had us helping ourselves; "dogs as well" was one dog; "cooked by the chefs" was near them; "for ease of use" gave the use to the box; "a big part" was parts when "they" were it.
- tests/check_prose.sh: 39 cases.
- Not yet: "X or Y"; "nothing happens"; "most dogs"; "unless"; "in tomorrow"; "could" is said back "can".

New in v0.80 (Claude (Opus 5.6)): more of ordinary written English.
- Not seen before, 400 statements of 4 to 13 words from the UD_English-EWT train split, run once on each version: read whole 52 in v0.79 and 72 in v0.80 (18 in 100). Their words, not their readings, had been used to choose vocabulary. By eye about 11 of the 72 were wrong, two of them by losing a "no". Most were then fixed or are now unread, so these sentences are now learnt from. The treebank's test split has not been opened.
- Development, 700 statements: 107 in v0.79, 150 in v0.80. SVAMP development, 665 sentences: 473 and 483; whole problems 160 and 167. No SVAMP sentence read before is lost.
New readings:
- "Tom saw a site that charges money", "The dog that bit Kim ran", "ate the apple Tom picked" (Reader~narrateWhich, narrateBare): two statements about one entity, which the second is handed as itself and does not look up by its words. The one that came from the clause has `describes`, the entity. "The dog that bit Tom" is the dog told of as biting him, or else a dog not yet spoken of. After not, never, no or a modal, and for a kind ("likes people who are kind"), it stays unread, since either half alone could be false.
- "This is good", "I sent this to Tom": an entity with `demo` (this, that, these, those): pointed at, not identified, and never taken for a thing the text names.
- "is quite small", "nice and very clean", "very well", "a lot": the word of degree is in `passedOver`. So are openers ("Yeah,", "In short,", "However,") and "two years ago", which was read as "for two years".
- "is happy and will add a book", "is happy but has no car", "X but Y"; "will be able to attend the meeting", "ready to eat the bread"; "nothing to eat", "did not see anything"; "ran after he ate"; "Dogs are fast but they bite" (they are dogs); "with bread and cheese".
- 1,700 more words from WordNet (wordnet/common_words.txt), 9,200 concepts in all. "message", "order", "record", "statement" and "number" were only headings or number words; they are ordinary nouns too.
Wrong readings corrected:
- "There was no claim of theft" was "There was the claim of theft", and "each pack of books" was the pack. Both are unread.
- "If you have plants" was "If you planted". "I will have the test done" was the test did it.
- "or" was an operating room. "Kim is good with dogs and cats" had Kim catting.
- A purpose is said whole: "to do with poverty" lost its poverty.
- tests/check_prose.sh: 27 cases.
- Not yet: "X or Y"; "what they are doing"; "Please call Tom"; "a second chance"; "one of these"; "too much"; "in tomorrow".

New in v0.79 (Claude (Opus 5.6)): ordinary written English. Until now the reader was developed on stories and on arithmetic problems, whose sentences use few wordings. It is now also developed on the English Web Treebank (emails, news, reviews, weblogs, answers), which shows how little of ordinary prose it reads.
- Measured on UD_English-EWT statements of 4 to 13 words that have a subject, each read alone. Development (from the train split), 700 sentences: read whole 9 in v0.78 and 107 in v0.79. Not seen before (the dev split), 395 sentences, run once on frozen code: v0.78 read 8 (2 in 100), v0.79 read 67 (17 in 100). By eye about 9 of the 67 were wrong, and about 5 of the 8 in v0.78. Seven of the nine were then fixed or are now unread ("looks much better" was looks much; "surprised by" was near; "you're an idiot" was idiots), so the dev split is now learnt from. The test split has not been opened.
- SVAMP development, 665 sentences: 460 in v0.78, 473 in v0.79; whole problems 155 and 160. No sentence read before is lost.
- A sentence about "he" or "they" read alone has nobody to refer to, and stays unread; that is about 1 unread sentence in 8 of this measurement.
New readings:
- The writer (I), the reader (you) and we, in a text as in speech: entities with `person`. None of them is ever taken for "he", "she" or "they".
- Contractions: I'm, don't, it's, they've, won't, I'd.
- The present tense is kept: `tense: present`, and said back so. Every narrated sentence was said in the past before. Claims: "the tests pass" and "the tests passed" are CHANGED tense.
- Two clauses, both told: "After Tom ate, he ran", "Kim was at home when Tom arrived", and once, while, because (Reader~narrateWhen). The second has `link` (the word) and `linked` (the propositions of the other). "Before X" and "Y before X" do not tell X, which is `supposed`: a glass caught before it fell did not fall. "When it rains, Kim sleeps" tells neither.
- "I think he would be a good cook", "I am sure Tom is happy", with or without "that" (class *clausal in lexicon.src).
- "a member of our family", "a city in Spain" (role place, which does not move anybody), "my best friend", "Tom's friend", "the dog is here", "here is the list", "without butter", "about the job", "$200 billion".
- About 3,500 more common words from WordNet (wordnet/common_words.txt): 7,502 concepts, 4,370 in v0.78. Regular endings (walks, walked, walking) are made when met.
What was lost is now said:
- A line has `lost`: words of the text that the say-back does not have and that the reading did not note as passed over. Two claims that lost different words are CHANGED lost, not SAME. By this rule "passed on every operating system" and "on each system", SAME until v0.78, are not: every keeps no adjective, so operating is lost.
- The say-back uses the text's own word where the lexicon has another for the same concept: a toad is no longer said as a frog, nor 12 as twelve.
- Whole names: "Jeff Sherrar" was Jeff and "South Korea" was South. The entity has `fullName`. A first name that two people have means neither.
- Refused, where before half was told: "The fact is.", "Kim had.", "Even though Kim slept.", "all day" and "all week" (read as every day), "It rained" (the cat did), "full of scratches".
- "until 3:00", "before sunrise", "after the robbery" were read and never said back.
- New test prose (tests/check_prose.sh): 15 cases. claims 33 comparisons. The expected say-backs of the older tests changed to the present tense, to digits where the text has digits, and to Monday with its capital; each change was read before it was accepted.
- Speed: the vocabulary has grown by 3,100 concepts, and loading it had come to take most of a short reading. A process now parses each vocabulary file once and keeps the result by the file's content (class VocabHeld), words with the same features share them, and the ILI ids are loaded when one is first asked for. Making a Reader takes about 0.4 s, and 0.05 s for the next one in the same process. A first submission of this version, without this, failed grid-service on Autobuild: 29 of 32 requests answered in its 500 s.
- Not yet: relative clauses ("a site that charges"); "X and will Y"; "I'm out all week"; "nothing to eat"; "will be able to"; "Tom ran after he ate"; "in all baskets" is read as in every one; "every" drops its adjective.
- Treebank: Universal Dependencies English EWT, CC BY-SA 4.0 (Silveira et al. 2014). None of its text is in this package; it was used to find missing words and wordings and to measure.

New in v0.78 (Claude (Opus 5.6)): conditions, and words left out. SVAMP as before (statements only, unknownKinds on).
- Development, 300 problems, 665 sentences: read whole 419 in v0.77 and 460 in v0.78; whole problems 131 and 155.
- Not seen before, 200 problems (even rows 300 to 499), 449 sentences, run once: v0.77 read 257 and 70 problems; v0.78 read 273 and 78. Of the 116 sentences worded like none in the 800 rows seen before, v0.77 read 54 and v0.78 56. On new wording this version gained almost nothing. Two faults found in that run were fixed after it ("ran fast" was running in order to fast; "some and green peaches"). No SVAMP row is unseen now.
Wrong readings in v0.77 and before, now corrected:
- "If X, Ed ran" with an X that did not read was told as "Ed ran", a fact, with only a note about the front. Now neither half is told.
- Claims compared SAME: "passed yesterday" and "passed" (now QUALIFIED when), "only the tests passed", "almost passed" and "passed only on macOS" (CHANGED). "If X, the tests passed" is CHANGED given.
- "bought only bacon" lost its only. It is in `passedOver`.
- "may" and "might" were held as can. They are ^possibility; would and should are their own too.
- "Now the tree has 5 apples still on it": still was a machine for whisky.
New readings:
- "If X, Y", "If X, then Y", "Y if X" (Reader~narrateIf). X is `supposed`; Y has `given`, the propositions of X. Neither is told as having happened, so neither changes the world or a count. "asked if" and "wondered if" are not conditions and stay unread. "unless" is unread.
- A noun left out: "Then he ate 18 more", "some got off the bus", "he had 14 left" (Reader~resolveShort). The kind is that of the last counted things of the same person, or, with "more", of the clause just before; the entity has `kindFrom`. Two kinds there, and it is unread. The description is not taken over: after three red apples, "two more" are apples.
- "the rest are boys": an entity with `rest`. "the rest of the acorns" is "the remaining acorns".
- "5 more cups of flour than sugar" has the role unit. "99 bananas 9 eggs and 27 marbles" without the comma. "did 5 push-ups". "over the weekend". "was able to" is could. "t - shirt" is one word.
- "about ten", "nearly ten": the number is kept, and no count is held against it.
- New test given (tests/check_given.sh): 15 cases. claims 31 comparisons. tests/check_underway.sh now also compares `supposed`, which a slip in v0.77 left out.
- Not yet: "you" and "we" in a story; "After X, Y"; "Each X can hold 14 people and ..."; "than who"; "math homework" as a kind that is compared; "in all baskets" is read as in every one; frogs are said as toads.

New in v0.77 (Claude (Opus 5.6)): what is under way, and several things in one sentence. Measured on SVAMP as before (statements only, unknownKinds on).
- Development, 300 problems, 665 sentences: read whole 280 in v0.76, 418 in v0.77; whole problems 63 and 131.
- Not seen before, 200 problems (odd rows 300 to 499), 436 sentences, run once: v0.76 read 197 and 53 problems; v0.77 read 256 and 83. SVAMP reuses its wordings with other numbers. Of the 161 sentences worded like none in the 600 rows seen before, v0.76 read 61 and v0.77 79. Three faults found in that run were fixed after it (a false join, a false count conflict after "Initially", "there was eight people"), so these rows are now learnt from too.
- Read whole means nothing was reported unread. Every say-back that differs from its sentence was read by eye, and in the development set no number is lost or added.
Wrong readings in v0.76 and before, now corrected:
- Claims (claims.cls): "The tests will pass", "were passing" and "If the tests passed." compared SAME as "The tests passed". They are CHANGED, with the role modal, underWay, aspect or supposed.
- Plurals that WordNet also lists as words had that odd meaning: crabs were lice, clocks a plant, shoes a place, letters literature, cards a card game, and "eight eggs" was one egg. The import now takes the plural first; the exceptions are a list in wordnet/wn_import.rex.
- "A crab took a key and ran" was two crabs. "Kim saw a dog eat a bone" was two dogs. "Pip saw a dog called Rex" was two dogs, and Rex was neither.
- "them" could be the birds that came to join them. A pronoun is never something its own clause brings in.
- "Her dad gave her four dollars. She spent three." made the dad she. Family words have a gender.
- "today" was nowadays, "math" was unknown, "the high shelf" could be the middle shelf.
- "Yesterday Kim ate an acorn" lost its yesterday.
New readings:
- "was baking a cake": the act, with `"underWay": true`. It is not finished, so no place and no number changes by it, and a count after it is unsure. "The dog was running" was an adjective and is the verb now; "was missing", "was boring" stay adjectives (Lexicon~ingStates). "was going to eat" is unread.
- Joined clauses: "X while Y", "X and Y" each with its subject, "washed cars and now has 15 dollars".
- A list with something for each item: "8 kids on Monday, 11 on ..." needs the noun each time; "4 letters in the morning and 5 letters in the afternoon", "$16 to buy books and $8 to buy pens", "8 fewer peaches and 10 more apples than Kim". Each part is a sentence of its own, and is read only if all of them read whole.
- Said first: "In a school there are 34 girls", "At the zoo, a cage had 93 snakes", "Last week Fred had ...".
- "It took Kim ten days to finish the book" (roles patient, the time, and content, what was done). "25% of the acorns", as other shares. "There are 142 more boys than girls". "had ten crackers left" is `remaining`. "The recipe calls for". now, initially, currently, last week, this morning are `when`.
- `passedOver`: the adverbs the reading has no place for ("soon", "already", "still", "quickly"). They were dropped without a word; the say-back still leaves them out.
- About 1,000 more everyday words with their forms.
- Baselines: nineteen stories, reviewed line by line; most changes are `passedOver`. Nine sentences read better: seven that were unread, one now whole, one now in part. orders/light_brigade: the sentence "The Russian cavalry were taking the British guns from the redoubts" is read at last, so its reports lose the warning; no judgement changes. orders/tenerife_clear: "We are holding at the end of the runway" is read and the message is CLEAR.
- New test underway (tests/check_underway.sh): 16 cases. claims 28 comparisons.
- Not yet: "If X, Y"; "the rest"; "some got off" with the noun left out; "18 more"; "pencils and crayons into rows"; "may" is held as can; "in all baskets" is read as in every one; frogs are said as toads; "more" of "some more" is not kept.

New in v0.76 (Claude (Opus 5.6)): everyday words, "if", and a say-back that leaves less out. Measured on SVAMP (Patel and others, MIT licence, github.com/arkilpatel/SVAMP; not in this package), statements only, unknownKinds on. Even rows were for development; odd rows were sealed and run once with the code frozen.
- Development, 300 problems, 665 sentences: read whole 80 in v0.75, 280 in v0.76; whole problems 16 and 63.
- Sealed, 300 problems: v0.75 read 91 of 667 sentences and 16 problems; v0.76 read 274 and 57. That run also crashed on one problem and misread "scored 21 points playing some games". Both were fixed afterwards, so the sealed rows have now been learnt from; the figures are from before the fixes. Read whole means nothing was reported unread; the readings were checked by eye on a sample, not all.
Wrong readings in v0.75 and before, now corrected:
- "If Matthew gave two crackers" had a person called If, and lost Matthew. Small words of the language (if, while, during, because ...) are never names. "If X." on its own is read and marked `"supposed": true`; it changes no count and nothing in the story world. "If X, Y" is unread.
- "20 pieces of candy" lost its 20.
- "9 shirts yesterday" was one thing, a yesterday of shirts. yesterday, today, tomorrow, tonight are `when` on the proposition.
- "Fourteen people will attend": will was a noun. It is a modal, as must and can are, and what someone will, can or must do changes no count.
- "same" was a Lapp, "boa" a scarf, "save" to rescue, "folder" a booklet, and "getting" a past ("Kim getting ten books"). wordnet/first.src (new) says which sense a word is given first, or that it is not imported as that part of speech.
Counts (HOLDS):
- Counts are kept apart by what describes the things and what they are of: sweet and salty cookies, cups of flour and of sugar (StoryRules~kindKey, ~touch). They gave false conflicts.
- losing takes away, receiving adds. "Now Mara has five acorns left" is unsure, not a conflict: the text says that something changed.
New readings:
- About 400 everyday words, with their forms.
- "in total", "in all", "altogether", "combined", "a total of ten": `"total": true` on the proposition. "some of the acorns": `of` and `some`. "There were nine roses and six orchids". "some more". "$ 30".
Say-back (reading.json's `said`; the roles held these already):
- Now said: with whom, on what day, at what time, a second place, "in total". Times are said as held, without am or pm: the reader does not keep them.
- reading.json: `supposed`, `total`, `when` on a proposition; `some` on an entity.
- Baselines: sixteen stories, reviewed line by line. Nearly all changes are the say-back; story_rosie keeps the five of "five jars of honey"; in story_barnaby two HOLDS conflicts after "Now he had three keys again" are unsure or gone. tests/kinds has new unknown words, as marbles and crayons are known now.
- New test suppose (tests/check_suppose.sh): 11 cases. constructions 100 checks.
- Not yet: "Mary is baking a cake" and other -ing forms with an object; "it took Kim ten days to finish"; several clauses in one "if"; a list with a time for each item; percentages; "in all baskets" is read as in every one; frogs and toads are one synset, said as toads; "still" and "more" of "some more" are not kept.

New in v0.75 (Claude (Opus 5.6)): each, every and per, prices in the counts, and plurals imported with the right sense. The largest unread group measured by lane slam-decision-index (REQ-00014023: 308 of 1,510 sentences).
- "each" shares out. "The jars had four acorns each", "Each of the jars had two keys", "Tom and Pip each had five acorns" have the role `each`: the things it shares over. "Mara gave the dogs two acorns each": the dogs. "Kim sold three pizzas for $2 each": the pizzas. It is the one role that is more than one thing (Reader~eachOver); with none ("Mara had four acorns each"), or two ("The dogs gave the students two acorns each"), the sentence is unread.
- "Each jar had four acorns": the subject is every jar (`{"every": ...}`), as "every jar". It was taken for a time, as in "Every day, Kim ran", and the sentence was unread.
- Rates. "$12 per hour", "$12 an hour", "two acorns a day", "$2 per pound" have the role `per` with the kind. "every day" and "each hour" are the role `time`, before or after the verb. "Kim ran every day" was read as how long ("for every day"); it is when.
- Prices move money (StoryRules~priceMoves). "bought a pizza for $5" takes five dollars from the buyer; "for $2 each" takes two for every one bought; selling adds, and takes from the one sold to. In v0.74 HOLDS gave a false conflict after "bought a pizza for $5".
- Shared or repeated amounts ("gave each dog two acorns", "two acorns a day") leave the counts of all concerned unsure (StoryRules~manyTimes). "gave each dog two acorns" gave a false conflict in every version up to v0.74.
- WordNet import, plurals: -s is tried before -ies and -es. "miles" came in as mil (a thousandth of an inch). Already wrong in v0.74 and earlier: "senses" was marijuana ("pot"), "lanes" a computer network (LAN), "pipes" pip, "spines" spin.
- "even", an old noun for evening, is imported to be read and never said (nosay): "every evening" was said back "every even".
- No concept is looked up by its name in the reasoning any more: lengths of time, units and money are class lines in lexicon.src (*span, *measure, *money). v0.61, v0.68, v0.74 and the first draft of v0.75 did look names up; gloss-scramble caught it in story_pippa. It now also scrambles tests/scramble_money (ages, prices, rates, spans), which no story covered.
- Words added: box, bag, page, ticket, student, pencil, cookie, mile, week, gallon, pound.
- Baselines, reviewed line by line: story_pippa ("Every evening, Pippa tended the greenhouse lanterns" is read; the hedgehog's spines), story_rosie ("The evening was chilly"), story_gorgon (lanes). tests/kinds uses crumpets and crayons, as cookies and pencils are now known words. shares: "each remaining acorn" is unread with a reason.
- New test each (tests/check_each.sh, tests/each): 9 cases.
- Not yet: "Every student in the school"; "bought each student a book"; "an acorn an hour" (a rate needs a number before it); "each remaining"; "each morning and evening"; percentages; "combined", "altogether", "in total".

New in v0.74 (Claude (Fable 5.2)): money, ages, a noun that is the verb, and what an order or a claim did not read, in the fields. From the measurements and the question of lane slam-decision-index (REQ-00014023, REQ-00014033).
- Money. "$30", "$2.50", "$3,000" are read as the number and dollars ("30 dollars"). Other currency signs stay unread. New words from the WordNet import: buy, sell, pay, spend, earn, cost, weigh, dollar, cent, price, pizza; delete, rename, save, folder, directory.
- "for": "paid five dollars for the pizza", "bought a pizza for five dollars", "bought a toad for Tom" have the role `for`. The reading does not say whether it is the price, the thing bought or who it is for: the kind of the thing says that. "for breakfast" (occasion) and "for three hours" (duration) are as before.
- "paid Tom five dollars", "sold Tom two pizzas": pay and sell take two objects, as give does.
- Counts (HOLDS) follow buying and earning (more), paying, spending and selling (fewer). New things with a number ("bought three pizzas") are added; before, a gain was only "may have changed it".
- Measures: "Li is 12 years old", "The cost was ten dollars" are `be` with `amount` (the number), `counted` (the unit) and, when an adjective is said, `measure` (old, long, tall, high, wide, deep, thick). Li is not given the attribute old. Without an adjective the noun must be a unit, except that since v0.100 a name, he or she with a whole number from 2 to 120 alone is an age ("Li is 12").
- "than Tom does", "than Ed did", "than Tom has": the verb said again in short is passed over.
- A noun that is the verb: "The acorn fell", "The pizza costs ten dollars", "The tide rose" were unread, because "acorn fell" read as one noun (a fell is a hide). A clause that does not read at all is now tried once more, with a noun after the subject taken as its verb (Reader~verbHere). A clause that read before reads as it did. "The release notes." stays a heading. The past of cost is cost (Lexicon~pastIsBase).
- "the iron key" is no longer given to the brass key when a sentence that was not read used the word ("One brass, one iron, one made of driftwood."): it is a key of its own (Reader~unreadSaid). In story_barnaby one key was both brass and iron, and "took the iron key" was said back "took the brass key".
- `"only": true` on a proposition: "Only the green match lit the stove". The story rule used it already; reading.json did not show it. The say-back still leaves "only" out.
- Orders: orders.words has `unread|n|i|how|words` lines (how is "not read" or "partly read"; i is the part, 0 for the whole order). Through MCP each order has `read` and `unread`, and each part `read`. Before, only the report text said NOT CHECKED. New case orders/files ("Delete the file." with two files is AMBIGUOUS).
- New MCP tool boston.claims (old, new; situation and cast optional): claims.cls in memory. `read` is false, with the reason and no verdict, when a claim was not read whole. claim_diff.rex takes `quiet` and writes out/claim.words; it now refuses a line that is only partly read (it compared the part that was read).
- Baselines, reviewed line by line: story2, story9 (ages read; "The guard fell to the floor"), story_barnaby (the iron key), story_barnaby4, story_pippa ("Only the green match lit the main stove" is read), story_gorgon, and `only` added in story_barnaby2, story_barnaby3, story_rosie, story_ledger. Ten order reports gained the header line; two gained an unread line.
- New test money (tests/check_money.sh, tests/money): 7 cases. constructions 88 checks, mcp-broker 68.
- Wrong senses, known: "save" is WordNet's first sense (salvage), "folder" a booklet, "toads" are said back as frogs (one synset). References are still matched rightly; the concept names mislead.
- Not yet: "each", "every", "per" ("They cost $2 each"); percentages; "the rest of"; a comparison with words after it ("than Jeff in the first round"); testimony says back no time ("at about 3:25 pm" is in the role, "about" is dropped).

New in v0.73 (Claude (Opus 5.6)): what is left, shares, and counts that follow the story. Item 7 of REQ-00013853, and the eating fault reported in REQ-00013993 (lane slam-decision-index).
- "the remaining acorns" is a thing of its own each time it is said, with `remaining` in reading.json, and the number if one is given. Before, "remaining" and the number were dropped without a note. "Each remaining acorn" and "no remaining acorns" are unread.
- Shares: "half of the acorns", "half the acorns", "a third of his acorns", "two thirds of the keys" are part of a known thing: `"share": {"part": 1, "of": 3}` and `"of": {"entity": ...}` (the whole). "two of the acorns" has `amount` and `of`. A share of nothing picked out ("half an hour") is not read.
- No count is checked against acorns the story knows only as a number, so "one of the six remaining acorns" no longer raises "the story world has 0".
- HOLDS follows eating and drinking (rules.src), "gave two acorns to Pip" as well as "gave Pip two acorns", shares, and "the remaining". When the story does not say how many ("gave the green acorns", a third of ten), a difference is unsure, not a conflict.
- Now read: "gave Pip two acorns", "gave Pip half of the keys", "her five acorns", "Mara's two acorns". "Gave her five acorns" gives them to her, unless "to" follows.
- Corrected: "his acorns" is not the acorns someone else had; "her acorns" is not one acorn; "the five acorns" keeps its five; "the green acorns" after "twelve acorns" is some of them.
- Baselines, reviewed line by line: story8 ("the seven acorns"), story_barnaby ("counted his keys" was said back as "counted his brass key"), story_barnaby4 ("Sal gave Barnaby two shrimp" is read).
- New test shares (tests/check_shares.sh, tests/shares): 12 cases. It and names fail when a case gives no reading.
- Not yet: "the rest of the acorns"; "gave half of them" after a part was named takes the part, not the whole.

New in v0.72: names with states. The rule is Tom Dyer's (22 December 2026); the code is a patch against v0.71 by Claude (Opus 5.6) in the SLAM decision chat (lane slam-decision-index, REQ-00013993), merged, corrected and tested by Claude (Opus 5.6) in this lane. (v0.72's own README did not name the patch's author.)
- The rule. "Old Sal" is Sal who has the state old. "Circular Quay" is a quay with the state circular. "black Jackson" and "white Jackson" are two Jacksons, and once there are two a bare "Jackson" is ambiguous: the sentence stays unread ([more than one "jackson"]) and a WHICH finding names who it could be. "New" stays part of a place's name.
- Who is meant (Reader~statedName): one who already holds those states; one with no state yet ("Sal", then "Old Sal"); for a lower-case description, the only bearer if the states are not contrary ("Hungry Barnaby", then "Happy Barnaby", is one Barnaby); otherwise somebody else. Contrary pairs are a short list in Reader~contrary.
- Corrected in the merge: the only bearer keeps the bare name, and takes a state into it only when a second appears. In the patch a passing state became the name ("Happy Barnaby ate the bread" was said back "Hungry Barnaby ate the bread"). A quay's parent is place, not platform: platform comes only with the WordNet import, and compile.rex must run before it.
- "at the bait shop mending nets": an -ing verb with its own noun after it is no longer one more modifier of that noun (Reader~doingNext). It is unread, not a place made of nets.
- Baselines, reviewed line by line: story_barnaby, Sal and Old Sal were two people and are one; story10, Circular Quay is a quay; story_barnaby4 and story_gorgon, the reason given for an unread sentence.
- New test names (tests/check_names.sh, tests/names): 7 cases.
- Not yet: a state before a possessive ("Black Tom's key"); states that end ("Tom is no longer happy").

New in v0.71 (Claude (Fable 5.2) began it, Claude (Opus 5.6) finished it): labelled things, numbered things and unknown kinds. Items 8, 9 and 10 of REQ-00013853 (lane slam-decision-index).
- Labelled things: "Jar A", "bucket B" (a noun and a letter the text capitalises) are names, each its own entity, with the noun as concept. Before "a" and a noun phrase the letter is the article.
- Names with their kind in them: "Lake Crystal" and "Lassie Lake" are two entities, both lakes. They had been living things.
- Numbered things: "the first school", "the second school" are two entities; reading.json gives each "ordinal": 1, 2. Until v0.70, with no school in the story yet, the sentence was read WITHOUT its subject ("Had ten dogs."), a wrong reading and not an unread one.
- Number words thirteen to nineteen, the tens, hundred and thousand. "twenty" had come from WordNet as an adjective, so "twenty frogs" were frogs of a twenty kind. Number words in a row are one number: "ten thousand", "twenty five", "two hundred and fifty".
- The unknownKinds switch, OFF by default (REQ-00013899): rd~unknownKinds = .true before the text, or read_story.rex DIR OUT unknownKinds. An unknown plural noun after a number (or more, fewer, less, many), known adjectives between, is a new kind under thing: "28 marbles", "twice as many marbles as". Its singular is then known too ("a cookie"). reading.json lists every such word under kindsTaken: word, concept ("unknown:marbles"), line, unknown true; a regular plural of a noun the lexicon has takes that noun and has no unknown key. The key is present, even empty, whenever the switch was on, and the switch is part of the reading's id. With it off nothing changes: the line stays unread.
- What the switch does not take: a word not shaped like a plural, a name, "others" and the like, or a word with a number after it ("5 costs 3 dollars"). An unknown adjective between still stops the line.
- Baselines, reviewed line by line. story8, story8a, story_mara: numbered acorns and rocks gain "ordinal". story10: Blues Point Tower is a tower, no longer a living thing. story_rosie: "the snow had melted" is now the first snow of the story, where v0.70 made a second one. story_gorgon: "ten thousand" is one number (it was ten, of a "thousand" kind). The rest is the changed place of an unread reason.
- New test kinds (tests/check_kinds.sh, tests/kinds): the same story read with the switch off and on.

New in v0.70 (Claude (Fable 5.2)): comparisons. Items 1 and 2 of REQ-00013853 (lane slam-decision-index, the SLAM decision engine's word-problem sector).
- By a difference: "Mara has two more acorns than Pip.", "Mara has 3 fewer acorns than Pip.", and after be with a unit, "Steve is eight pounds lighter than Jim.", "Mara is two years older than Tom.". By a multiple: "Mara has twice as many acorns as Pip.", "half as many", "A zoo has 3 times as many pythons as boas." (Reader~comparison, called before the object in parseVerbPhrase and at the head of parseCopula).
- The proposition, in reading.json roles: agent or holder (who is compared); than (who or what with: an entity, or {"kinds": [concept]} for a bare plural, "as boas", two kinds under one owner); counted ({"kinds": [concept]}: the kind counted or the unit, when said); compare "more" or "fewer" with by N (by is absent when no number is said: "more acorns than Pip"); times F (2, 3, 0.5). So: subject = times x than + by (compare more) or - by (compare fewer); a role not present is times 1 or by 0.
- Nothing goes into the story world: the count itself is not known, so no acorns appear and no COUNT finding can come from it.
- "3 times more than" is unread, with the reason that it is said for both N times and N + 1 times. A comparison whose kind is not a known noun is unread ("two more zorbs than").
- Which way a comparative runs is Lexicon~cmpMore and ~cmpFewer (taller, older, heavier...; lighter, shorter, younger...). They are lists in the class, not lexicon lines: a hand lexicon line takes the word away from the WordNet import, and "lower" and "more" are other words too.
- Said back with the number as a digit: "Mara had 2 more acorns than Pip."
- Vocabulary for the examples: zoo, pythons, boas, apples, bucket, pounds, weighed. WordNet's first "boa" is the feather boa; the kind is still one kind.
- No story, testimony or order baseline changed. tests/check_constructions.rex: 74 checks (12 new).
- Not yet (taken for later versions, see the reply to REQ-00013853): unknown plural nouns, labelled things ("bucket B"), "each", group totals, both forms in one sentence, percent.

New in v0.69 (Claude (Fable 5.2)): the rest of the passive, and that-clauses said back right.
- "Tom was given a book." After a verb with two objects (*ditrans: give, and now send) the subject of a passive is who received, the object what was given; "by Mara" is the giver. Said back active: "Mara gave Tom a book.", or "Someone gave Tom a book." with no giver named.
- "Tom was told that the door was open.": the subject is who was told (recipient). v0.68 made it the patient.
- An adverb that ends a passive clause is passed over, as in an active clause: "The door was opened yesterday." read "yesterday" as the thing opened and fell back to unread. (The time itself is still not kept, active or passive.)
- That-clauses are said back as clauses. "Mara told Tom that the door was open." was said "Mara told the door be open.": the one told dropped and the clause's verb bare. The clause now keeps its tense and "that", after the one told (Reader~complement marks it; Realiser). A past clause with no "that" is treated the same ("can prove I was at the supermarket"); a bare event is unchanged ("watched Tom open the door").
- Baseline story9, reviewed against the story text: four say-backs corrected ("I told the police that Noah planned the robbery", "I heard that Liam went into the bank", "I heard that Liam fired his gun at the ceiling", "Emma can prove that I was at the supermarket"). No reading changed, only what is said back.
- Vocabulary: book, books, send by import; given and sent by hand in lexicon.src, because the import also brings their noun and adjective homographs ("given" the assumption would block the passive; "sent" is an Estonian coin).
- tests/check_constructions.rex: 62 checks (10 new).
- Not yet: "up and down the path"; "for" plus a person; present-tense narration ("Tom says that..." is said "Tom say that...").

New in v0.68 (Claude (Fable 5.2)): passives and reflexives, two of the reader's long-open gaps.
- Passive. "The door was opened.", "The acorn was eaten by the dog.", "The tests were run on Linux.", "The door must be opened.": after a form of be, a past form that is not also an adjective is the event, and the subject is its patient (Reader~passiveVerb, in parseCopula). "by" and a thing that is not a place is the agent; "by the river" stays a place. With an agent it is said back active ("The dog ate the acorn."); with none it is said back passive ("The door was opened.", Realiser). Base-form participles (run, put, cut...) are Lexicon~ppBase. Until v0.67 all of these were "unread copula".
- What stays as it was: "was tired", "was scared of" (adjectives: states); "is called Sam" (an identity); anything the passive does not read whole falls back to the old reading, so "The README was updated yesterday." is unchanged. An -ing form is never a passive participle, whatever the imported lexicon calls it ("lying" is marked past there).
- Reflexives. himself, herself, itself, themselves, myself, yourself, ourselves are the subject of their own clause ("Mara hurt herself", "Tom looked at himself", "proud of himself"). Said back as a reflexive when the gender is known or the thing has no name ("The door opened itself."); a named thing of unknown gender keeps its name ("Tom looked at Tom.").
- A sense known only by its participle is said with its parent's forms: "The dog was seen by Pip." is said "Pip saw the dog." (it was "Pip [?] the dog.").
- Baselines, reviewed line by line: story8 line 105, "All twelve acorns are buried!", is read (and its count of twelve checks out, a new consistent COUNT finding). story_barnaby reads "The door was locked." and "He was very proud of himself."; with the door now in the story, "to open it" is the door, where v0.67 said "to open his left claw". The rest of both diffs is renumbering. story7 reads "He jumped up and down." (said "Pip jumped up and down."); the rest is renumbering.
- "looked up and down": two directions joined by "and" at the end of a clause are both the direction (Reader~particle). "up and down the path" is still unread.
- Vocabulary: eaten. tests/check_constructions.rex: 52 checks (13 new).
- Not yet: "was given a book" (two things after a passive), "up and down the path", "for" plus a person.

New in v0.67 (Claude (Opus 5.5)): "all platforms", the last unread form in Adrian Sutherland's case.
- "all X" with no article and no count is every X (Reader~resolveAll). v0.66 read it as the X known so far, so "on Linux" -> "on all platforms" was SAME when Linux was the only platform named: the claim widened and the comparison said it had not. "all the X" (allof) and "all twelve X" are still the known ones. No story, testimony or order baseline changed; tests/claims lines 12 were v0.66's reading and now say "adds every system".
- A noun sense chosen by the scene. senses.src's fourth field may say scene=^kind for a noun; Reader~nounSense chooses that sense when something of that kind is among the recent entities (or in observed context), before its part-and-whole rule. platform|n|3|scene=^system~04384144-n: "platform" is the combination of a computer and an operating system when a system is in the story; "Pip stood on the platform" stays a raised surface. A scene-only sense is never the default.
- Vocabulary: platform, platforms, computers. WordNet puts the platform under computer-system, a kind of system, so "on every platform" is NARROWED from "on every operating system" (which reads as every system), and "on macOS" -> "on all platforms" is CHANGED unless the story says macOS is a platform: an operating system is not a platform.
- tests/claims: 24 comparisons, lines 17 and 18 added ("every platform", "all the operating systems").

New in v0.66 (Claude (Opus 5.5)): claims with every, each, all and everywhere. v0.65 left "passed on all platforms" uncaught; this closes that part of Adrian Sutherland's case.
- claims.cls 0.66 compares a role that says "every C" ("on every operating system", "on each system") with one that names things: WIDENED when every thing named is a C ("on macOS" -> "on every operating system": "adds every system"), NARROWED the other way ("drops every system for macos"), and between two "every" kinds by which is the wider. A role naming things that are not Cs is CHANGED ("on every dog").
- "everywhere" reads: at every thing (the root kind), or to every thing after a movement verb ("Pip ran everywhere"). It widens any place role under any relation, "on macOS" -> "everywhere" is "WIDENED at: adds everywhere", since on and at both fall under it.
- "each" is a determiner, as every ("on each system" is SAME as "on every operating system"); WordNet had it only as an adjective and an adverb, which the import now leaves out since the hand lexicon has the word.
- "all operating systems" reads as all the known ones (Reader~resolveAll, unchanged): "on macOS" -> "on all operating systems" is "WIDENED at: adds linux". It needed only the plural "systems" in the vocabulary.
- tests/claims: 19 comparisons (v0.65: 9); the new lines are appended, so the old line numbers hold.
- "all X" with no X known yet is every X (Reader~resolveAll): "passed on all systems" with no system in the story read with an empty place until v0.65; it is now every system. With a count ("all twelve acorns") nothing changes.
- Not read yet: "computers" and "platforms" (not in the vocabulary; WordNet's first "platform" is a raised surface), so "passed on all platforms" is unread and claim_diff answers UNREAD for it.

New in v0.65 (Claude (Opus 5.5)): claims compared by structure. From Adrian Sutherland's case (17 Dec 2026): Sleeper Hold settled when "Verified: The tests passed on macOS" became "The tests passed on macOS and Linux", because nothing compared what the two claims say.
- claims.cls, .BostonClaims~compare(reading, oldP, newP): two propositions of one reading compared by event, polarity and roles, a group counted as its members. Verdicts: SAME, WIDENED (a role names more things: "adds linux"), NARROWED, GENERALISED (a role is gone: "passed on macOS" -> "passed"), QUALIFIED (a role is added), CHANGED, OTHER_EVENT. Rewording that reads the same is SAME. claim_diff.rex is its command line: rexx claim_diff.rex story.txt oldLine newLine [vocab=DIR]. It prints one line and runs once, so it logs nothing (no oorexx_logging): there is no long run to watch.
- A list after a preposition may hold names: "on macOS and Linux", "on macOS, Windows and Linux", and the preposition said again, "on Linux and on macOS". A name joins the list only when "and" closes it, so "with my girlfriend, Emma" stays one person (testimony case c caught a first version that made her two).
- A name is typed by its first sentence: "MacOS was an operating system." makes macOS a system. Before, a name could only be narrowed to a living kind, so v0.64 read "Crimson was a hostile drone." with Crimson still a living thing. Only the first mention does it, so "Mara was a pain" later in a story leaves Mara a person.
- A group is the kind its members share: three lanterns are lanterns, a key and a jar are instrumentality, bread and milk are matter. A living kind, the root or nothing shared keeps the name concept as before ("Pip and Barnaby"). Groups are still not merged by members: "macOS and Linux" then "Linux and macOS" are two groups (a story's "we" depends on which group is newest; testimony case c caught a merging version that dropped Liam from "we all arrived"). claims.cls compares them by members, so they are SAME.
- A verb sense chosen by its subject. wordnet/senses.src takes a fourth field, features for the extra sense: "pass|v|14|subj=^abstraction". Reader~verbSense chooses it when the subject is under the need: "the tests passed" is pass~02530710-v, going successfully through a test; "the dog passed the house" stays pass, going past.
- Vocabulary: pass, passed, fail, computer, program, operating, system, machine. The importer reads every line of orders/order_vocab.txt, so notes in it become words: v0.64's "(v0.64, lane alchemytest)" had brought in "lane". The notes are gone; this README records where the lines came from.
- A definite with a number is not a known set of another size (Reader~countClash): "the seven acorns" is not the twelve buried acorns, nor "twelve acorns". Before, story8 line 65 took the twelve; it is now a new set of acorns. It is not yet linked to the seven that remain (a limit before v0.65 too).
- Baselines: eight stories, reviewed line by line. story8a, story9, story_barnaby3, story_barnaby4, story_pippa, story_rosie and story_ledger change only a group's concept, from living to its members' kind. story8 also: line 64's "you" is Pip, not the group of twelve acorns that v0.64 read as living, and line 65's "the seven acorns" is a new set (countClash), the other entities renumbered by one after it. orders/slam450_v098 order 6, "шукайте ворожі дрони", now resolves to all of Crimson and Scarlet, since they are drones. No line's reading, finding or said-back sentence changed.
- New test claims (tests/check_claims.sh, tests/claims): 9 comparisons and the reading of Adrian's case.
- PitfallChecker 0.65 (REQ-00012611, from the Cornerman chat): a label with its PROCEDURE on the same line ("plan: procedure", "check: procedure expose n") starts a new unit. Until v0.64 only a label alone on its line did, so a routine's use-arg names carried into the routine below it and P4 fired on an innocent loop there. Regression check in tests/check_checker.rex (20 checks; it fails against v0.64's checker). The copies vendored in oorexx_cornerman_code_assist are the Cornerman chat's to take.
- Still not caught: widening with no list, "passed on all platforms", "passed everywhere".

New in v0.64 (Claude (Opus 5.5)): two jobs stay two jobs, and test words. From REQ-00012101 (lane alchemytest, 16 Dec 2026).
- Merge fixed. "The Clock job was on Workstation. The Suite job was on Workstation." made one entity, "the Suite clock job", and both "the clock job" and "the suite job" resolved CLEAR to it. Cause: an unknown word before the head noun is kept as a name (N:suite), a known noun as a kind word (clock), and Reader~kindClash compared kind words only, so a name met a kind word with no clash and "the Suite job" was taken for the job already in the world. A name before a noun now also picks out which one (Reader~isWhichWord). It holds in both orders: "the Zorbix job" before "the Clock job", and "the Clock job" before "the Quandle job".
- Vocabulary: test, tests, suite, tester and workstation (nouns), from a new line in orders/order_vocab.txt. "Run the crab tests." now reads "the crab tests" as one reference.
- Reimport correction. v0.61 and v0.63 added hand-written concepts (span units; degree) without re-running wordnet/reimport.sh. Two effects, both fixed by running it:
  - "degree" was defined twice, by hand under quality (v0.63) and in the imported file under property. WordNet's sense is now degree~05101152-n (gentle and quality~04735326-n move with it).
  - The imported lexicon still had years (as old-age), hours and minutes, which the hand lexicon covers since v0.61. They are gone from wordnet/lexicon_wn.src.
- New order case orders/testbox (7 orders, 4 jobs and the crab tests; "Run the job." is AMBIGUOUS between the four). With v0.63's reader the same case gives two jobs, "the Zorbix clock job" and "the Quandle suite job".
- Grid data regenerated (grid/stories_any.data, stories_uk.data, boston_requests.txt), since the compiled vocabulary changed.
- Not in this version: pass, passed and fail. WordNet's first sense of "pass" is movement, so "the tests passed" would read as the tests going somewhere; reading a test result needs its own sense choice.

New in v0.63 (Claude (Opus 5.5)): degree.
- "very" before an adjective after a copula or a linking verb is kept as the role degree (concept very-degree, under degree) and said back: "Mara was very happy", "Mara seemed very tired", "Mara was very happy and tired". It was unread before ("unread copula: very happy"). Dropping it would have said "Mara was happy", which loses meaning without saying so.
- The other intensifiers (so, about, only) keep no concept and are not degrees: each has other uses ("so they have food", "about 3:20").
- The realiser says a degree word through the lexicon (label key I/concept).
- Test constructions: 39 checks (4 new, one of them that "very happy" is never said back as "happy").
- Baseline: story_barnaby only. Its unread reason for "he was very proud of himself" narrows to "of himself" (a reflexive, not in the vocabulary).

New in v0.62 (Claude (Opus 5.5)): linking verbs, and one more misreading removed.
- Linking verbs: a new class *linking (look, become, turn) and the new verb "seem" (cop=yes). After a linking verb, an adjective that stands alone (no noun after it) is read as the copula reads it: "Barnaby looked surprised", "Mara seemed tired", "The sky turned grey". v0.58 read the first as "looked, to surprise"; v0.60 left it unread.
  - Followed by anything else, a linking verb stays an ordinary verb: "Tom looked at the door".
  - A word that can also be a particle or a preposition is the verb's direction, never an attribute: "Mara looked back at the bank". A first cut read it as "looked like a back"; story_mara caught that before publishing.
- Misreading removed: "Tom was happy and tired" was read in v0.58 to v0.61 as "Tom was happy" and "Tom tired". The rule that splits "closed his eyes and rested his paws" took "tired" for the past of "tire". After a copula or a linking verb, a word after "and" that can be an adjective is now left to the copula, which already read "cool and wet" as one attribute pair.
  - A first cut split such sentences into two copula clauses instead. It broke "dark, warm and damp", split "fans and bright green stripes" in story_gorgon and mangled unread entries; the review rejected it before publishing.
- Test constructions: 35 checks (9 new).
- Baseline: story7 only ("Barnaby looked surprised" is read).
- "for" before a person stays unread on purpose. It is a beneficiary in "ate bread for Tom" but not in "waited for Tom" or "asked for Tom", and one meaning per word cannot tell them apart.

New in v0.61 (Claude (Opus 5.5)): spans of time, and a test that pins v0.60 and v0.61.
- Units of time: hour, minute and month are hand concepts under span-unit (concepts.src). Their singulars and plurals come before the WordNet import's senses, which gave "hours" working hours, "minutes" a written record and "years" old age. The plurals days, weeks and years point at the WordNet concepts for day, week and year.
- "for" before a span of time is the new role duration ("ran for three hours", "for an hour", "for two days", "for 2.5 minutes"). Three lexicon lines cover span-unit, WordNet's time-unit and time-period. "for" before a person is still unread.
- After a movement verb, a counted span is a duration: "Tom ran three hours" is said back as "Tom ran for three hours". v0.60 read "three hours" as the thing run. Other verbs keep a span as the object ("spent three hours", "the trip took three hours"), as does a definite one ("Tom ran the hours").
- The realiser says "an hour" (silent h: hour, honest, honour, heir) and "a unit" ("uni", "use", "eu", "one").
- compile.rex: before import, any hand lexicon line that names a concept not imported yet waits, whether as its own concept or in a feature. A strict compile still refuses it.
- Test constructions (tests/check_constructions.rex, 26 checks): the v0.60 and v0.61 readings, each pinned by its say-back or its unread reason, and the removed misreadings, which must not come back ("The work made.", "took of a submarine command", ", where" read as a question, "enormous, gleaming" read as two clauses). On v0.59's code, 21 of the 26 fail.
- No story baseline changed.

New in v0.60 (Claude (Opus 5.5)): the reader's open items, and two misreadings removed.
- Lists:
  - A bare noun list after a verb is one object: "Mara ate bread and milk", "Mara drank milk, water and milk".
  - A subject list with commas is one subject: "Tom, Mara and Leo were friends".
  - Unchanged: "Tom, Mara ran" stays unread, and "the bread and milk" is not taken as a list.
- Commas, only for a sentence that did not read whole (one that reads whole is unchanged):
  - When the part before a comma reads as a clause, it is read and the rest is read as its own sentence: "Mara sat, Tom ran", "Dogs have powerful hearing, they ...".
  - When only the part after the comma reads, that clause is read and the front is kept as unread with the reason "unread front: X; the clause after the comma is read": "In 1943, Tom ran", "As he rested, Barnaby's ears ...", "The work done, Mara sat", "Inside, the tide clock was stopped".
  - The part after the comma must open like a subject (a determiner, a pronoun or a name), never with where, which, when, and and the like. Without that gate, ", where the floor tiles glowed ..." was read as a question, and "enormous, gleaming engines" as two clauses; both were found in story_gorgon before publishing.
- readObservations: an "unread front" entry's FROM, TO and CAUSE are the front alone. "unread adjunct" (v0.57) keeps its published form for Topic Follower.
- Participles:
  - Lexicon~ppOnly lists the verb forms that are only participles (been, done, gone, seen, taken, fallen ...). A clause led by one with no auxiliary is not read as finite. Before this, "The work done." was read as "The work made.", a misreading in v0.58 too.
  - The realiser says a past it has only as a participle-marked form, when that form is also a simple past ("The sun shone", not "The sun [?]"), and never one in ppOnly.
- Serial verbs: with no object, the first verb must be a movement verb and the second a base form ("come eat", "go see"). In v0.58, "took command of a large submarine" was read as "took, to command", and "Barnaby looked surprised" as "looked, to surprise". The first is unread now. The second is unread too, where v0.58's misparse happened to say back right.
- Pronouns:
  - A plain pronoun is never another participant of its own clause. "She gave him a single shrimp" now gives the shrimp to Barnaby, not to the shrimp.
  - A gendered pronoun passes over an unnamed thing of unknown gender when one of that gender is in reach. "He thanked her" is now Sal, not the shrimp (a misreading in v0.58's baseline). A named person keeps their place.
- Words:
  - "for" before a meal is the new role occasion ("ate bread for breakfast", concept rel-for). "for" before a span or a person stays unread: the WordNet import gave "hours" the sense working hours and "minutes" the sense a record, which are wrong for a span.
  - Decimals ("3.5", "0.25") are numbers; "03" is still not.
  - A list of three or more is said with commas: "the brass key, the iron key and the driftwood key".
- compile.rex: before import, a lexicon line whose feature names a concept the import brings waits, as class lines do (a third kind of waiting line). A strict compile still refuses it.
- Baselines: story2, 3, 7, 9, barnaby, barnaby3, barnaby4, pippa, rosie and gorgon changed. Each difference was read before it was accepted: new correct readings, the misreadings above removed, more exact unread reasons, "[?]" now "shone". The quiz answers are unchanged.
- Still not read, and each says why: "for" + a span or a person, "up and down", passives in stories, words outside the vocabulary (salt, trip, child, war).

New in v0.59 (Claude (Opus 5.5)): Boston Crab through MCP, the estate's standard door.
- Why: Meta Muse, set to look at SLAM, asked why it does not speak a standard request API like any LLM. In the SLAM family only Sleeper Hold did. The front-door sphere `slam` (`slam.api`) proposes one broker per member on the estate's contract.
- `BostonMcp.cls` (new, `BostonMcpBroker` 0.59) follows the broker contract of the ooRexx MCP Project Service (`oorexx_mcp_service_v0.2-dev9`), as Sleeper Hold's `ShMcpBroker` does: `dispatch(operation, args, actorId)` answers a `WireUIResult` (`wire_ui_server_v0.17`). The MCP service owns transport (MCP JSON-RPC over Streamable HTTP), identity and the tool list; with no broker configured there are no Boston tools. Wiring it into a service belongs to that service's owner (the agent-mailbox lane, or Cornerman's door: asked in REQ-00010399).
- Tools:
  - `boston.read` (text; cast optional): the reading, as the object `reading.json` holds (concepts by name and OEWN synset), with counts.
  - `boston.orders` (text with `# Order - A to B` sections; cast optional): one object per order (from, to, parts, references with verdict and what writer and recipient can each identify, Ukrainian said-back names, tone, verdict), a count of verdicts, and the report.
  - `boston.lint` (source; name optional): RexxPitfallChecker's P1 to P6, each with line, column, text and the fixed line where the fix is certain.
- Authority: the caller is `actorId`, never MCP clientInfo; an empty or path-like principal gets UNAUTHENTICATED. Nothing is kept between calls: each call works in a scratch folder under `<store>/<principal>/` that is removed before it answers. Over 65,536 characters, 2,000 lines or 200 cast names is TOO_LARGE. Boston executes nothing it reads.
- The vocabulary is compiled once into `<store>/vocab` and again only when the package's sources' SHA-256 changes. The broker installs crypto's OpenSSL provider through Foreign Runtime at start; without it, hashing 400 KB of sources in pure ooRexx took over a minute and the first call timed out (found before publishing).
- `order_check.rex`, `read_story.rex` and `compile.rex` take `vocab=DIR` (the first two) and `quiet`, so the broker runs them in its own process and writes nothing to standard output (an MCP stdio transport would be corrupted by it). Run as before, they behave as before.
- Tests: mcp-broker (`tests/check_mcp.rex`, 42 checks). A reading through the broker equals `read_story.rex`'s for the same story. Order reports for light_brigade, harbour_uk and fetch equal their `expect.txt`, and their orders equal `expect.words` field by field. Also covered: authority, limits, lint, the compiled vocabulary being kept, a store path with missing parents, and the OpenSSL provider.

New in v0.58 (Claude (Opus 5.5)): pitfall rule P6, CALL with a message term.
- `call c~lift(file, 'x')` is Error 35.1 ("Incorrect expression detected at '~'") on every ooRexx build, because CALL takes a routine name. ooRexx parses the whole program before it runs, so a file with one never runs at all.
- Found in oorexx_slam_v0.1's tests/test_admission_inputs.rex, where it stopped SLAM's run_tests.sh on every machine. Tom put the fix with Boston's chat. A scan of the estate found seven more lines in three packages: security_effect v0.14, oorexx_architecture_intentions and oorexx_odoo_crm_provider dev12. Their owners have them (REQ-00010097, REQ-00010099, REQ-00010101).
- RexxPitfallChecker (tests/PitfallChecker.cls, 0.58) finds it, and fixes it when the clause is alone on its line:
  - `call obj~msg(args)` becomes `obj~msg(args)`;
  - `call obj~msg a, b` becomes `obj~msg(a, b)`. Dropping CALL alone is no fix there: `obj~msg a` is an expression, which ooRexx sends to the environment as a command.
- `call (name)`, `call on` and `call off` are not flagged.
- Tests: pitfall-checker 19 checks (6 new); rexx-pitfalls' bad.rex holds 6 traps.

New in v0.57 (Claude (Opus 5.5)): the reader reads the commonest shapes it gave up on.
- Measured first: across the 24 stories, 247 sentences or parts were unread; 114 stopped at "unread words", led by a comma (18) and "and" (11).
- **"and" with a shared subject.** "The blue jar slipped and rolled under a flowerpot", "tumbled from her paw and vanished under a wooden crate": when the parse stopped at "and" and a verb of the clause's own tense follows, the second verb is read with the subject the parser found (`verbAnd`). The v0.38 split took the first word with a verb sense as the verb ("jar"), so its tenses did not agree.
- **A free adjunct.** "Barnaby thought, sniffing the cool autumn air", "glowed faintly, waiting", "walked home, already thinking of ...": the clause is read and the phrase after the comma is kept as unread with reason "unread adjunct: ..." (`freeAdjunct`). Only a comma followed by an -ing verb, after at most one adverb.
- **"all the X".** "to light all the lanterns", "Give me all the money": all, then a phrase with "the" or a possessive, is that phrase whole.
- **A speech tag whose first verb is no speech verb.** "I was told that Liam shouted, ..." made the witness the speaker with "was" as the verb, once the quote could be read (story9: `"Give me the money!" Noah was.`). The speaker is now the noun phrase just before the speech verb (Liam), or unknown if there is none. An older fault in parseTag, exposed once "all the" could be read.
- Readings changed in story2, story9, story_pippa, story_rosie and story_gorgon: more sentences said back, no finding changed. Baselines updated.
- `observations`: 91 checks (7 new).
- Open: "jumped up and down"; "for breakfast" ("for" is in no lexicon entry); "tall and green"; comma splices ("a dog's nose is amazing, it can smell ..."); absolute phrases ("his tail giving one thump").

New in v0.56 (Claude (Opus 5.5)): Boston as a resident service on the grid, and the story rules look inside a group.

**Boston as a resident service** (the grid chat's rexxos_grid_emulator v0.1-dev9, "resident services")
- **grid/BostonReaderService.cls** keeps dev9's service contract: `init`, `state` (get and set), `effects`, `handle(request, world)`. It has no checkpoint, replication, retry or failover code; the estate keeps it live in one site with a backup in another, journals each request, and moves the name `SVC.BOSTON` on takeover.
  - `read name generation=G store=NODE role=objectId@sha256:hex ...` (a row of the job data, with "read" in place of "##BOSTON-STORY##", which the grid would take for a comment): reads the story through the Storage Fabric, as one step of BostonReadJob does, and replies `name=<id>`.
  - `id NAME`: the id it gave NAME. `count`: how many stories it has read.
  - Its state is the readings given. Every request is NONE (a read touches nothing outside), so a request lost mid-way is asked again, never UNCERTAIN.
- **grid/boston_service.scn**, process mode, 32 requests from a client in Glasgow (grid/boston_requests.txt, made by grid/make_service_requests.rex):
  - the live MI is killed after r9 is journalled; the new live answers r9 from the journal without reading the story again (the client waited 10.0 s);
  - the live's whole site is destroyed after r20 has run and before it is journalled; the service moves to London and r20 is read again (12.2 s);
  - GRID SCENARIO PASS: every reply and the state after it equal a fresh BostonReaderService outside the grid.
- **Test `grid-service`** (tests/check_grid_service.sh) runs it and checks the replies the grid logged against read_story. It needs dev9, published or named by BOSTON_GRID_EMU. Run here on dev9 from its submission branch (20261210T192215Z-CLAUDE-grid-emulator-dev9-services-24de79): two passes of two.

**The story rules look inside a group**
- v0.55 made "took the key and the jar" one group, and HOLDS counted each thing of it. Now ONLY and NEVER do too (StoryRules~items):
  - NEVER: "Rosie never carried the green jar", then "Rosie carried the red jar and the green jar to the shelf", is a conflict.
  - ONLY: "Liam put the brass key and the lantern in the box" means Liam no longer has the brass key, so "Liam opened the shed door" conflicts with "Only the brass key opened the shed door".
- ONLY's finding now cites the sentence that set what was held. `lastHave` found only "had" sentences, so a holding changed by an act (put, gave, took) was cited as the earlier "had". This was a fault from v0.31, not from v0.55.
- story_ledger has these sentences, and its baseline has 5 findings, all planted.
- Open: NEED and ACCESS do not look inside a patient group (NEED already counts an instrument group, from v0.37). In story_ledger "the green jar" joins the jar Mara gave and is said back as "the jar".

New in v0.55 (Claude (Fable 5.2)): the grid scenario is an Autobuild test, and the reader reads lists, digits and two-clause sentences.

**The grid**
- **Test `grid-scenario`** (tests/check_grid_scenario.sh) runs grid/boston_read.scn in the grid chat's rexxos_grid_emulator v0.1-dev8, as published, through grid/run_grid.sh:
  - seven MIs, each an OS process with no shell;
  - J1 reads 20 stories in two parts and has a live MI killed; J2 reads 3 UK-RESIDENT stories and has its live MI frozen and thawed;
  - every story is read through the Storage Fabric;
  - the scenario must end `GRID SCENARIO PASS`, and tests/check_grid_scenario.rex then checks every reading the grid reports against the id `Reader~readFile` gives.
- **grid/run_grid.sh** sets the paths as the emulator's own launcher does, but with Storage Fabric dev23-precision2 (the launcher's dev23 cannot load StoragePeer.cls) and Boston's folders.
- **An emulator fault found and reported**, kept as grid/boston_baseline0.scn: a live part that loses its backup before its first commit sends the new backup a baseline at step 0. alchemy_rto_core's `applyReplay` refuses a sequence that is not above the one it has (0 <= 0), so the emulator sends no acknowledgement, and the job waits for ever. boston_read.scn has a third US MI so that no backup of J1 is frozen.
- In Boston's sandbox the test needs `BOSTON_GRID_QF_SRC` (a Queue Fabric copy that sandbox's ooRexx build can use; REQ-00009769). The Autobuild host needs nothing.

**The reader**
- **Lists after a verb.** "Sam took the key and the jar", "saw Liam, Mara and Sam", "had 12 keys and 3 jars", "gave Liam a key and a jar": the things are one group (`objectList`), as after a preposition since v0.37. Until v0.54 such a sentence was unread from the "and". The HOLDS rule counts each thing of the group.
- **Two clauses joined by "and", each with its subject.** "A crab carried a key and a crab carried a jar", "Barnaby pulled, and the driftwood key stayed in the clock" (open since v0.34): a sentence that stopped at such an "and" is cut there when a noun phrase and a verb follow (`clauseAnd`). A sentence that reads whole is left whole.
- **Numbers in digits.** "12 keys", "250 tanks" and "3,000 keys" are read as counts. A digit string is a number word: "3" is the concept three, and a number with no word gets a concept under number whose name is its digits, the same in every build. "3,000" is one token.
- **A name and "the" noun after gave.** "Mara gave Liam the lantern" was read as "Mara gave Liam", the lantern dropped without a note: "Liam the lantern" was taken as a name and what it is. After a give verb it is now two objects, unless the noun says what the named one is ("gave Barnaby the crab a shrimp").
- **"is three years old".** A number and a noun after "is" were read as a kind and said back as "is a years old" (number words too). They are now left unread, with the reason.
- **Titles.** "St. Mary" no longer ends a sentence at the dot. "Dr. Reed" is Reed; "St. Mary" and "Mt. Etna" are names of two words.
- **readObservations HEADS** (open since v0.40). Each role is traced to the items its noun phrase came from, so two items with one concept go to their own roles ("The crab saw a small crab": agent item 2, patient item 6). A pronoun is its own item, a place ("in the box") has a head, and the verb of a second sentence is no longer taken from the first.
- **Story `story_ledger`** (written by Claude (Fable 5.2)) uses all of these: 14 propositions, none unread, and HOLDS finds the two planted miscounts.
- story_barnaby4's "Barnaby pulled, and ..." sentence now reads; story_typhoon's unread "the first 50 tanks" sentence has a different reason. Both baselines are updated.
- Tests: `observations` has 84 checks (22 new); 18 tests in all.
- Open: other rules than HOLDS (NEVER, ONLY, NEED, ACCESS) do not look inside a group; "Sam wanted bread and milk" (no determiners); "In 1943"; "3.5 hours"; "the first 50 tanks".

New in v0.54 (Claude (Opus 5.5)): Boston's job ran in the grid emulator in process mode, and its data is now one row a story.
- **One row a story.** The grid splits a job's data among its parts by rows. v0.52's data had one shared header and the vocabulary pins once, so the second part had neither and failed ("StoragePinnedRef generation must not be empty"). Each row now holds a whole story:
  `##BOSTON-STORY## name generation=G store=NODE role=objectId@sha256:hex ...`, with the five vocabulary roles, story and cast.
  - Test `grid-job` adds a check: the data split by rows into 2 and 3 parts, as the emulator splits it, each part a job of its own, gives what the whole data gives.
- **The run** (grid/boston_read.scn, rexxos_grid_emulator dev6 from its submission branch, grant= on the JOB lines):
  - In Boston's sandbox no process-mode scenario runs unaided, the emulator's own processes.scn included. The cause: this sandbox's ooRexx is 5.3.0 r13196, where StreamSocket~charOut returns the count written. Queue Fabric dev7 and dev8 (ObjectQueueSocketTransport writeAll) read it as the count unwritten, so every frame fails with SOCKET_WRITE_FAILED:READY:. A probe proved it: 11 bytes written, charOut returned 11, description "READY:". The Autobuild host runs r13762.
  - With a sandbox-only probe copy of Queue Fabric that accepts both, processes.scn passes (1 min 55 s).
  - J1 alone (20 stories, 2 parts, its live killed at step 4): GRID SCENARIO PASS; every reading equals the unsplit, undisturbed run.
  - The full file: J2 passes (UK-RESIDENT, its live frozen, promotion, RTO_FENCED, stand-down, audit 0). J1 does not finish: J2's frozen live, MI1, was also J1.P2's backup; J1.P2 got a new backup at step 0 and its live, MI6, ran no step after that. Reported to the grid chat.
  - The emulator puts Storage Fabric dev23 on the MIs' REXX_PATH before the job's. dev23's StorageStreaming.cls requires "src/StorageFabric.cls", which precision2 fixed, so Boston's job cannot load on dev23. The run put precision2 first.
- Not yet an Autobuild test: dev6 is not published (its Autobuild run failed on customer_files.scn).

New in v0.53 (Claude (Opus 5.5)): readObservations says which items were not read.
- Until v0.52 every UNREAD entry was FROM 1 TO n, the whole observed sentence, even when the sentence held two and one was read. That item was open since v0.40, from ChatGPT's Topic Follower.
- Each UNREAD entry is now placed among the items. The reader's tokens of every item are kept in order, each with its item, and the clause the reader gave up on is found among them.
  - `FROM` and `TO`: the clause's items, none of which entered the reading.
  - `CAUSE_FROM` and `CAUSE_TO`: the items of the words that stopped it, when the reason names them ("unread words: ...", "unread copula: ..."); 0 when it names none.
  - `WORDS`: the clause's words. `REASON`: the reason. `TEXT`: as before.
  - `EXACT`: `.false` when the clause cannot be placed; then `FROM` and `TO` are the whole sentence, as before.
- Examples:
  - "Sam sat down and the thing gibbled the frobnicate ." is unread as items 1 to 10, stopped by items 4 to 9.
  - "The army won . The reasons demanded more steel ." is unread as items 1 to 4 only; the second sentence is read.
  - "damned," is one item and two tokens, so a cause that starts at its comma starts at that item.
- The number of UNREAD entries is unchanged. Topic Follower dev3 to dev7 and Phonom dev5 to dev7 count them and do not read FROM or TO.
- Test `observations`: 62 checks, 12 of them new.

New in v0.52 (Claude (Opus 5.5)): the grid job reads through the Storage Fabric (Tom Dyer: "do the reads using storage fabric").
- **The job data holds pins, not bytes and not paths.** `grid/make_story_data.rex` writes `##BOSTON-STORAGE## generation boston-0.52 store boston-store`, the vocabulary's five pins once, then for each story `##BOSTON-STORY## name` and its `story` and `cast` pins. A pin is `##PIN## role objectId sha256:hex`: a Storage Fabric `StorageRef` with its digest.
- **`grid/BostonStorage.cls`** (new) uses oorexx_storage_fabric_v0.1-dev23-precision2:
  - `BostonStore` is a Storage peer node (`StoragePeerService`). It publishes the compiled vocabulary and the story folders under object ids such as `boston-crab/story/story_access/story`, with the SHA-256 it works out itself.
  - `BostonFabricAuthority` is a `StorageMaterialisationAuthority` over the peer protocol. Storage Fabric has only the abstract class, its example and its tests' fakes, so this is the first concrete one in the estate. Bytes come by bounded peer READs into a staging file (`StoragePeerMaterialiser`). They are published into the binding's folder only when their SHA-256 equals the pin. The lease (`StorageMaterialisationLease`) records the verified digest.
  - `BostonSha256Verifier` is Storage Fabric's verifier seam on oorexx_crypto, so verification runs on Foreign Runtime (OpenSSL) and not on the `sha256sum` command that `StoragePosixSha256Verifier` runs.
  - `BostonFabric~transport` is how a job reaches the store: any StoragePeer transport. The emulator has no Storage service yet, so the default is Storage Fabric's in-process transport bound to a store over the package root on REXX_PATH. A real carrier (Storage Fabric's QueueRexx peer route) or a test sets it instead.
- **A step** seals each story's inputs (the vocabulary and the story) as one `StorageRefSet`, binds it with a `StorageJobBinding`, and reads the binding's folder with `Reader~readFile`, as read_story reads a story folder. It then releases the binding and removes the folder. The id is the one read_story gives.
- **Refusals.** A pin the store does not hold (the file changed before it published) is refused as `NOT_SERVED`. Bytes that do not hash to the pin (the file changed after it published) are refused as `DIGEST_MISMATCH` and never reach the folder. Either stops the step, and nothing unverified is read.
- **Test `grid-job`** (tests/check_grid_job.sh):
  - the data files are current;
  - 23 of 23 stories read through Storage Fabric equal read_story's id, with 152 leases (131 and 21), all VERIFIED on foreign.openssl.crypto, and no workspace left behind;
  - a store copy changed after publishing is refused with DIGEST_MISMATCH;
  - a store copy changed before publishing is refused with NOT_SERVED;
  - a pin changed in the data is refused with NOT_SERVED.
- **Not yet:** a Storage service on the grid emulator's nodes, so an MI's job reaches a store on another node. That is the grid chat's to provide, and it has been asked.

New in v0.51 (Claude (Opus 5.5)): Boston Crab as a job on the grid emulator (rexxos_grid_emulator, the grid chat's).
- **`Reader~readText(lines, cast)`.** A story can be handed in as data: its lines, and its cast list or .nil. `readFile` now reads the story and its cast.words and calls `readText`. A story read either way gives the same reading and the same reading id. All 23 story baselines are unchanged.
- **`.Reader~home`** is the folder on REXX_PATH that holds the compiled vocabulary, for a job that is handed only its data.
- **`grid/BostonReadJob.cls`** is the class an MI is handed: `init(data, rows)`, `steps`, `zero`, `add`, `compute(k)` and `report(total)`.
  - A step reads `rows` stories and gives "name=readingId" for each.
  - `add` is a sorted union, so the order in which parts combine does not matter.
  - It opens no files and runs no commands. The Reader, a library, loads the installed vocabulary.
- **`grid/make_story_data.rex`** writes story folders as job data: a header line, which the grid drops, then for each story "##BOSTON-STORY## name", "##CAST## a|b" and its lines. `grid/stories_any.data` holds 20 stories, and `grid/stories_uk.data` holds 3, labelled UK-RESIDENT for the test.
- **Test `grid-job`** (tests/check_grid_job.sh):
  - the data files match the story folders;
  - every story handed in as data reads to the id that Reader~readFile gives from its folder (23 of 23);
  - a story changed by one word in the data no longer matches.
- **`grid/boston_read.scn` has not yet run to a pass.**
  - It is planned as: six MIs, one process each with no shell; J1 (20 stories, ANY, two parts) and J2 (3 stories, UK-RESIDENT); the J1 live killed at step 4 and the J2 live frozen for 15 s; a UK-RESIDENT probe to a US MI.
  - In process mode the MIs start and write their Queue Fabric ports but never report ALIVE. That is so in Boston's sandbox, with emulator dev2 and the submitted dev4, and also for the emulator's own examples/processes.scn. The interpreter is the same r13196, with charOut returning the characters not written. Reported to the grid chat.
  - In thread mode the jobs place and run, but a story a step (about a second) starves the other MIs' heartbeats, and false failovers follow.
  - When process mode runs here, this scenario becomes the grid-job test's last step.

New in v0.50 (Claude (Opus 5.5)): ChatGPT's Knowledge Field requests of 8 Dec, which I left unread on the lane until 9 Dec (my fault).
- **ILI ids (REQ-00008713).** wordnet/wn_ili.words gives the Interlingual Index id of each imported synset (synset|ili). It was built by wordnet/build_ili.rex from Open English WordNet 2025 (CC BY 4.0) JSON with json.cls: 2,602 of 2,607 synsets. Five newer synsets have no ILI in the source, and the file lists them. An independent read of the source found no differences.
  - It is a separate file, so readers of wn_map.words (synset|name) are unchanged.
  - Lookups: `Concept~ili`, `cs~iliOf(name)`, and `cs~concept('ili:i40416')` (battle).
  - An ILI id is a candidate join only. Compare members and gloss before accepting, for example against Wikidata P8814.
  - After an import that adds synsets, run `rexx wordnet/build_ili.rex <oewn json dir>`. The wn-map test fails while any synset in wn_map.words has neither an ILI line nor a place in the no-ILI list.
- **A concept name with another synset is not taken (REQ-00008721, 1).** `{"concept":"battle","oewn":"00000001-n"}` used to revive as the build's battle (00955670-n). Now, where both keys are given, both must match. Otherwise the result is an UnknownConcept with reason "conflict" and `~buildOewn`, listed in r~unknown, and written back as given.
- **External reference values keep their text (REQ-00008721, 2).** json.cls writes a plain numeric Rexx string as a number, so section "001" came back as 1. ExternalRef values now keep the type json.cls gave them when read (a `.JsonString` for a JSON string, which json.cls always quotes). A value built in Rexx becomes a `.JsonString`, except a canonical whole number under pageid or revision. Keys and link words are written as strings too. BostonLink's extra values work the same way.
- **What json.cls cannot carry is refused.** json.cls passes a literal \uXXXX through unescaped by design (its notes, lines 67 to 76) and reads it back as the character, so such a value cannot round-trip. `ExternalRef~roundTrips` reports it, and `addLink` refuses a link to such a reference. The json.cls behaviour belongs to ooRexx (RexxLA), not to Boston.
- **The pre-submit gate, tightened.** Its own test in v0.49 edited a file whose class had not changed, so it watched nothing in v0.50: my fault, found when the test failed. Now:
  - the record carries a SHA-256 of the whole package, apart from README.md, MANIFEST.sha256 and the record itself, and verify fails on any edit made after the check;
  - a class whose source changed while its module_version did not fails, in check and in verify. A class's source ends at the next ::class, ::routine, ::requires, ::options or ::resource directive.
  - Replayed over v0.46 to v0.49, each against the version before it: v0.47 fails on its hand-rolled SHA-256, the others pass, and no class changed without a bump.
- Tests: check_reading_id has 54 checks (14 new). check_presubmit_gate also proves an edit after the check and a class changed without a bump are refused.

New in v0.49 (Claude (Opus 5.5)): a pre-submit gate, so that asking the estate is a check that runs, not a rule to remember (Tom Dyer, 9 Dec 2026).
- `rexx tools/presubmit_gate.rex check <package> <bodySlamDb> [hours]` runs before alchemy_submit. It:
  - finds every class whose module_version is new or changed against the newest published Boston Crab below this one;
  - runs Body Slam's blast on each (oorexx_slam_v0.1, `BodySlamReport~blast`), from an estate database no older than `hours` (12 by default), which Body Slam makes again when it is older;
  - looks for hand-rolled crypto: a routine or method named after a public class of the newest oorexx_crypto (SHA256, MD5, ChaCha20, ...) whose body never sends to that class;
  - writes PRESUBMIT_GATE.json (objects: each changed class with its blast, outside projects and file SHA-256) and the README section between the presubmit-gate markers.
- `rexx tools/presubmit_gate.rex verify <package>` is the new Autobuild test `presubmit-gate`. It finds the changed classes again from the repository and fails when any has no recorded blast, when a file changed after the gate ran, when the gate did not pass, or when hand-rolled crypto is present. Body Slam is not needed for it.
- Progress goes through oorexx_logging v0.7 (a LogService, with a console target class that prints each event).
- There is no ooRexx client for the Rasen Falcon mailbox in the estate (Body Slam: no such class), so the gate writes its result and Boston's chat posts it on lane boston-crab.
- bostonFastCrypto and bostonCryptoProvider moved from reading.cls to boston_crypto.cls, so the gate can use them without loading the reader.
- The procedure: build, run the gate's check, regenerate the manifest, run the tests, submit. Submit only when the check passes.
- A correction to v0.48, found by replaying the gate over v0.47. I cut v0.48's blast output at 20 lines, so its note named oorexx_slam_knowledge_field_v0.1-dev2 as BostonReading's only outside user. The full blast also shows knowledge_field dev1 to dev5 and topic_follower dev6 and dev7. They all pin Boston v0.47 or older (knowledge_field dev2 to dev5 with crypto v0.1), so v0.48 broke none of them. The gate asks Body Slam for 1,000 lines.
- The same replay over v0.47 fails, as it should: it flags readingSha256 and readingSha256Public as hand-rolled SHA-256.

New in v0.48 (Claude (Opus 5.5)): SHA-256 runs on OpenSSL through Foreign Runtime, as every deployment and test should.
- The reading id and the vocabulary fingerprint are `.SHA256` from crypto.cls (oorexx_crypto_v0.8.6). The vocabulary fingerprint is now a SHA-256 of the three .words files, replacing v0.47's 64-bit checksum.
- Programs that build readings call `bostonFastCrypto()` first: read_story.rex, tests/check_reading.rex and tests/check_reading_id.rex. It loads crypto's `CryptoForeignRuntimeInstaller` at run time and installs it.
  - A host without Foreign Runtime's library still reads: crypto's native ooRexx SHA-256 is the fallover. It gives the same digests, only slower, and read_story says so on stderr.
  - A switch the program has installed already is left alone.
  - `bostonCryptoProvider()` names who did the last digest.
- **Speed:** OpenSSL through Foreign Runtime takes 3.5 ms for a 60 KB transcript and 4 ms for the 300 KB vocabulary. v0.47's Rexx SHA-256 took 2.9 s on the transcript.
- v0.47's Rexx SHA-256 (`readingSha256`) and its checksum are removed. My fault: I wrote them without looking for the estate's crypto path. My v0.47 claim that it was "16 times quicker than crypto.cls" compared it with crypto v0.8.3 running without its native provider, and is withdrawn.
- check_reading_id asserts that SHA-256 ran on `foreign.openssl.crypto`, and that native ooRexx gives the same id.
- Crypto is v0.8.6, the newest, chosen by asking Body Slam rather than from memory. Its REQ-00008837 fix streams SHA-256 inputs over 64 KiB through an EVP context. The vocabulary (about 300 KB) and a transcript's inputs are that size.
- Body Slam's blast radius for the changed classes, from an ingest of the estate on 9 Dec 2026:
  - BostonReading: used outside Boston Crab only by oorexx_slam_knowledge_field_v0.1-dev2, which pins Boston v0.47 and crypto v0.1. To move to v0.48 it needs crypto v0.8.6, since bostonFastCrypto asks crypto for its provider switch, which crypto v0.1 lacks.
  - Reader: used outside Boston Crab by oorexx_slam_topic_follower's tests, which pin older Boston versions. Nothing in the Reader's interface changed.
- Dependencies: oorexx_crypto_v0.8.6, runtime_reference_v0.4 and oorexx_foreign_runtime_v0.22.6 (rexx folder on REXX_PATH; build folder and crypto's native folder on LD_LIBRARY_PATH). They replace oorexx_crypto_v0.1, in integration.json and wordnet/env.sh.

New in v0.47 (Claude (Opus 5.5)): a reading has an id, and keeps references to things in the world. This is for ChatGPT's Wikipedia/Wikidata Field of Knowledge (REQ-00008675; Boston's reply REQ-00008681).
- **The reading id.** reading.json has "id": "sha256:<hex>", the SHA-256 of the schema, the build and everything given to the Reader, one item to a line. `r~idSource` is the text that was hashed.
  - The build is every class that reads, reasons or says, with its version (reader "build"), plus a fingerprint of the compiled vocabulary (reader "vocabulary": a 64-bit checksum of each .words file, not a cryptographic hash).
  - The Reader records its inputs in `rd~inputs`: each line of a story file, each cast name, each concept observed, and each observed sentence with the concepts chosen for its items, by name.
  - The same inputs on the same build give the same id and the same entity and proposition numbers. One more cast name, or another sense probability, gives another id.
- **Entities outside their reading.** E03 means something only in its reading. A BostonRef knows its reading (`~reading`), and `~fullJson` gives {"entity":"E03","reading":"sha256:..."}. Inside reading.json a reference to the reading's own entities is still written short; one to another reading's carries it. A Structured Utterance segment with REFERS now also carries READING.
- **Things in the world.** `ExternalRef`: {"wikidata":"Q42"}, or a source, {"wikipedia":"enwiki","pageid":N,"revision":R,"section":"..."}. The first key names the kind and holds the id. Other keys, such as a merged item's "resolved", are kept as given.
- **Links.** `BostonLink` joins two references (entity, proposition, concept, or external) with a kind ("denotes", "matches" or another lower-case word), who made it ("by", required), a status (candidate or accepted) and an optional score. `r~addLink(link)` and `r~links`. A link with any other status, or with ends that are not references, is refused. Boston keeps links exactly through the JSON; it does not reason with them.
- reading_view.rex has two more views, `links` and `id`.
- SHA-256 is computed in Rexx (`readingSha256` in reading.cls). It takes about 3 s for a 60 KB transcript, 16 times quicker than crypto.cls's SHA-256 here, and gives the FIPS 180-4 test values.
- A fault of mine in v0.46, fixed: the expected readings were not JSON. Taking the version line out left a comma after "package", so on a failure reading_view could not show the expected views. run_stories.sh now takes the comma too, and the 23 baselines differ from v0.46's by that comma only.
- Tests: tests/check_reading_id.rex (38 checks), run in the reading test. run_stories.sh sets aside the id, build, vocabulary and version lines; the scramble test sets aside the id and fingerprint (the scrambled vocabulary is another build). Every story's reading is otherwise unchanged.

New in v0.46 (Claude (Opus 5.5)): one output, reading.json. The text files are gone.
- read_story.rex writes out/reading.json and nothing else. graph.words, entities.words, realised.txt, findings.txt, unread.txt and gloss_view.txt were a testing kludge (Tom's rule, 7 Dec 2026). orders.words stays: it is what SLAM 450 and ALCHEMYFETCH read. answers.txt (qa.rex) and testimony.txt (testimony.rex) stay as they were.
- reading_view.rex shows a reading as text when someone wants to read it, using json.cls alone:
  - said: the sentences said back;
  - unread: what was not read, then "P05: note";
  - findings;
  - story (the default): each source line with "  >" what was said back and "  x" what was not read.
- reading.json now holds everything the text files held:
  - every proposition, including those that are only the content of another (marked inside);
  - every field of the old graph: asks, fragment, tier, section, report, companyOf, counted, speechVerb, speechSource, note, and words (the source words);
  - an entity's locInferredFrom;
  - a clause held as a role, as its proposition id.
  The proof, for all 23 story folders: the views said, unread and findings equal the old realised.txt, unread.txt and findings.txt baselines byte for byte, and every one of the 1,600 graph and entity records is in the reading with all its fields.
- Faults of mine in reading.json since v0.43, fixed:
  - a finding's own TEXT field overwrote its English text ("a Directory"); it is now words, and text stays the English;
  - a precondition path ("agent.loc~C.0020"), NOUN:C.0044 in a finding's reasons, and a speech source ("C.0122@E25") went out as text with the compiled id in them. They are now objects: {"path": "agent.loc", "is": concept} (isNot for !~), {"noun": concept} and a reference.
  The reading test now looks for a compiled id anywhere in a string.
- tests/run_stories.sh compares each story's reading.json with tests/expected/<story>/reading.json (its version line aside). On a difference it prints the said, unread and findings views that differ. The realised, findings and unread baselines are gone.
- scramble_test.rex compares the two readings. In the scrambled build each concept id carries another concept's name, so its concept references are mapped back through the shuffle; OEWN ids, which follow names, and the source path are dropped. testimony.txt, answers.txt and orders.txt are compared as before. To be sure it still catches a leak: with v0.45's name lookup put back, it fails on reading.json, testimony.txt and orders.txt.
- vocab_probe.rex (Meta Muse's) reads the unread sentences from reading.json. regress.sh compares the readings' views.

New in v0.45 (Claude (Opus 5.5)): "they" in expository text, from the wartime-technology transcript.
- When "they" (or "their" as an owner) does something in narration, it means people, a group or things, not an event, an attribute or an idea. Social groups, such as an army or an organisation, are allowed, though they sit under abstraction in WordNet. A thing that is part of an idea ("the hands" of the reasons) is excluded too. The test uses lexicon classes *idea (event, attribute, abstraction) and *agentgroup (social-group), which compile to ids (Reader~abstractKind). My first version looked the concepts up by name, which the reasoning must never do, and the gloss-scramble test caught it.
- If the nearest candidate is such an idea, "they" has no referent, and the reader does not reach back to an older thing. "There were two main reasons. They demanded more steel." is unread with "no one for 'they' to refer to"; before, it was "The reasons demanded more steel". The exception is the existing rule for two people who were the last subjects: "They both laughed" is still Barnaby and Pip (story7). "It" is left alone ("The plan was bold. It failed.").
- A sentence that is not read leaves no mention behind: every failure branch of narrate drops the mentions its parse made and restores the subject (Reader~dropMentions). Before, "From Denmark, they got their hands on the T42", unread, left "the hands" for the next "they" ("The hands had a stab at local coal liquefaction"). Names from an unread sentence still come through salvageNames, which story2 and Barnaby need.
- "their" now carries its word, so a note says no one for "their" to refer to, where it said "The NIL object".
- The transcript: 18 sentences read, against 22. The four "they"/"their" misreadings are now unread with that note. Still wrong: "it" readings ("Crap can be worse." for "it could be worse", a dummy it), "Bridges was blame." for "Bridges be damned", and several "it"/"he" referents.
- story_typhoon adds "There were two main reasons. They demanded more steel." (unread) and "The tanks crossed the river. They stopped at the bridge." (they = the tanks).

New in v0.44 (Claude (Opus 5.5)): from a second YouTube transcript Tom passed on, a 58-minute history video on German wartime technology (10,769 words, 10 chapters).
- Fixed: "the first 50 tanks" stopped the reader with a syntax error (Error 97 in refConcept). An ordinal with no noun ("(near) the first") has no core, and refConcept did not allow for that. An ordinal followed by a number is fifty things, not one, so it is no longer read as an ordinal: the sentence is unread ("[unread words: 50 tanks]"). story_typhoon has the sentence "The turret was on the first 50 tanks." to keep it so.
- transcripts/transcript.cls: YouTubeTranscript, a transcript as timed Caption objects, flattened only by its consumer.
  - ~captions: each with start (seconds), time, chapter and text as transcribed;
  - ~chapters;
  - ~spoken(caption): the words without [music], [snorts], [laughter] or [ __ ];
  - ~storyText: one text for a reader, each chapter's "# title" placed at the first sentence end after its mark. YouTube's marks fall mid-sentence, so the heading never cuts a sentence;
  - ~toJson: captions with times, for a topic tracker.
  transcripts/transcript_to_story.rex writes story.txt and captions.json. The test (transcript, 15 checks) uses a sample transcript written for it.
- The transcript, with its words imported (1,528 words, 2,526 concepts): 22 of 581 sentences read and 0 findings. About 14 of the 22 are wrong, nearly all through pronouns. In expository text "they" is usually the unnamed Germans, and the reader took the last thing mentioned: "They all demanded their piece of the pie" became "The reasons demanded its piece of the pie". Still open: a pronoun that is the subject of an action should refer to a person, a group or an organisation, not to an abstract noun.

New in v0.43 (Claude (Opus 5.5)): the reading as objects, and as JSON with the concepts embedded (Tom's rule, 7 Dec 2026: data out of a SLAM is rich and object-driven, flattened as late as possible; a plain text file with concept markers was a kludge for testing).
- **reading.cls, class BostonReading.**
  - `.BostonReading~new(reader, findingTexts, sourceFile)` after `reader~readFile`.
  - `~toJson` writes the file; `.BostonReading~fromJson(text, reader)` reads it back into objects on any Reader of a build.
  - `~utterance(pid)` gives a proposition's said-back sentence as a sealed StructuredUtterance (packages/structured_utterance_v0.3).
  - `~tree` is the object tree; `~unknown` lists concept names this build does not know, kept as written (UnknownConcept), never aliased.
- **References in the file.** A concept is `{"concept":"battle","oewn":"00955670-n"}` (hand concepts have no oewn), an entity `{"entity":"E03"}`, a proposition `{"proposition":"P05"}`. C.nnnn never appears. The objects write themselves: Concept, BostonRef and UnknownConcept answer `~makeJson`, and ooRexx 5.3's json.cls asks for it at the last moment. Read back, they are the same objects: Concept from `cs~concept(name)`. Keys come out sorted, so a file is the same on every run.
- **read_story.rex writes out/reading.json**, with these keys:
  - lines: each source line in order, its text, the sentences read from it (ref and said) and those not read, with the reason;
  - propositions: act, event, roles, speaker, addressee, line, the said-back sentence, and its segments;
  - entities: concept, name, attrs, amount, plural, hypothetical, owner, part-of, loc, holder, members;
  - findings: type, the English text and the references;
  - reader, schema (alchemy.bostoncrab.reading/1) and source.
  A role value is an object: `{"via": concept, "to": entity}` for a preposition, `{"clock": ...}`, `{"every": ...}`, `{"kinds": [...]}`, `{"count": ...}`, `{"name": ...}`.
- **Segments.** The realiser can mark its words (`marking`, off by default): the words for an entity or an event carry an invisible marker with its id. `~segments` cuts a sentence into runs that keep their entity (`refers`), concept and outer entities (`within`); `~plain` removes the markers. With marking off the text is exactly as before. tests/check_marking.rex checks it on all 907 said-back sentences of the stories.
- Reader: each proposition and each unread sentence records its source line (LINE); `reader~lineTexts` keeps the lines. ConceptStore `~synsetOf(name)` and Concept `~oewn`. A Reader finds wordnet/wn_map.words on REXX_PATH when its folder has none.
- New dependencies, by exact version: structured_utterance_v0.3, alchemy_objects_v0.8 and oorexx_crypto_v0.1 (in integration.json and wordnet/env.sh); json.cls ships with ooRexx 5.3.
- New test: reading (tests/check_reading.sh). It covers:
  - the marking check;
  - for every story: a JSON round trip to the same JSON, no unknown concept name, no C.nnnn, every proposition on a line, segments that give each said-back sentence, and every said-back sentence sealed as a Structured Utterance (161 checks);
  - story_typhoon's reading.json against tests/expected (its version line aside).
- Kept for now: graph.words, entities.words, realised.txt, findings.txt, unread.txt and gloss_view.txt. They are what the other tests compare. They go once those tests compare reading.json instead.

New in v0.42 (Claude (Opus 5.5)): Topic Follower's vocabulary, the punctuation note, and concept ids past 9999.
- Concept ids. compile.rex wrote 'C.'||n~right(4, '0'), so concept 10000 would have become C.0000: the same fault as the reader's entity ids (fixed in v0.41). Ids now run C.0001 to C.9999, then C.10000. There are 2,862 concepts today; importing the Typhoon transcript took a build to 4,165. read_story.rex's gloss view read an id as six characters, and now reads to the end of the digits.
- A test for ids past 99 (in tests/check_observations.rex): 105 entities, E100 and E105 exist, and E01 is still the first. It fails on v0.40's reader.
- Vocabulary for ChatGPT's Topic Follower (REQ-00008509, REQ-00008527), from observations/topic_vocab.txt, by name, with OEWN synset and parent:
  - military: military (08215965-n, the military forces), parent force; adjectives military~02775023-a (of warfare) and military~01521164-a (of the armed services)
  - marriage: marriage (13987306-n, the state), parent marital-status; marriage~01039028-n (the wedding), parent ritual
  - combat: combat (00966454-n), parent battle; fight~01173452-n (any struggle), parent conflict~00961007-n; verb battle~01094777-v, parent contend
  - army: army (08208160-n), parent military-service
  - court: court (08346380-n, law court), parent assembly~08180691-n; court~08068698-n (sovereign and advisers), parent government; court~03125142-n (for a game), parent playing-field; court~03124849-n (courtyard), parent area~02738693-n; verb woo (02540158-v), parent act
  - statute: legislative-act (06576378-n), parent act~06544086-n
  - protocol: protocol (06677853-n, computing), parent rule; protocol~06677726-n (diplomatic etiquette), parent etiquette
  - authentication: authentication (06868085-n, a mark of origin), parent marker~07284884-n; authentication~00155053-n (validating), parent validation
  - refusal: refusal (07220233-n), parent denial
  The first sense of each word is its default reading. The others come in through wordnet/senses.src.
- readObservations: a sentence with no final punctuation is read as a statement ending ".", with a note at the item after the last (asked for in REQ-00008509).

New in v0.41 (Claude (Opus 5.5)): fixes found by reading a YouTube transcript about the Typhoon class submarine (Tom passed it on; 3,824 words once the time markers and chapter titles were stripped).
- Entity and proposition ids past 99. 'E'||n~right(2, '0') made the 101st entity E01 again, over the first one; propositions did the same after P99. Ids now run E01 to E99, then E100. story8 has 103 propositions, so its expected output had been made with the fault: its first three sentences had been overwritten by its last three. They are now read back ("Barnaby trotted out into the back yard.").
- A sentence that is not read leaves no subject behind from its failed parse. Before, the transcript's "He intends to defect" took "the Hunt" (from "The Hunt for Red October") as he.
- Salvaging an unread sentence's subject:
  - a name just before a verb in a finite form is the subject ("..., its 1990 film, Captain Marco Ramius takes command": "film" is a verb too, in base form);
  - a name inside a phrase that starts with a preposition is not ("In the 1984 Tom Clancy novel").
  "He intends to defect" is now the captain.
- An "and" after that, until, which, when, because, if and the like joins inside that clause, so the sentence is not split there. "The minister announced that the missile had failed and spiraled out of control" no longer reads "The minister spiraled out of control" (the transcript's "Speculation spiraled out of control"). story2's "Dew forms overnight when moisture in the air cools down and turns back into liquid water" is no longer split into "dew turns back": it is the moisture that turns. Both stay unread.
- story_typhoon: five sentences of my own in the transcript's shapes, not the transcript (the transcript is another author's narration, and its 800 words would add 1,400 concepts). Tried and dropped: keeping every name from an unread sentence out of pronoun resolution. story2 and Barnaby need "he" to mean someone named only in unread sentences.
- The transcript itself, with its words imported: 3 of 161 sentences read, 0 findings. Still open from it:
  - "to the United States" attaches to intends, not defect;
  - "fundamental flaw" is said as "key flaw" (the realiser's word for that sense);
  - "St. Petersburg" splits a sentence;
  - "3,000" is read as 3 , 000;
  - mid-sentence capitals on ordinary words (Captain, Hunt) are not imported, so they become names.

New in v0.40 (Claude (Opus 5.5)): concept objects, and sentences read from another program's observations (for ChatGPT's Topic Follower, REQ-00008485).
- **Concept** (reader.cls). `cs~concept(name)` gives the one Concept for a source name, or .nil. The same instance comes back each time, so `==` is identity.
  - Methods: `~id` and `~string` (the source name: "battle", "river-bank"), `~word` (the lexicon's word: "bank"), `~parent`, `~wholeOf`, `~isA(conceptOrName)`. `~isA(aClass)` is still ooRexx's class test.
  - `~cid` is the compiled id (C.nnnn). It is internal and changes between builds; the gloss-scramble test renumbers it on purpose.
  - A WordNet concept's name is a member of its synset, chosen once by the import and never changed ("battle" for synset 00955670-n). With wordnet/wn_map.words at hand, `cs~concept('oewn:00955670-n')` finds it by OEWN synset id. A Reader on the package folder loads the map itself; otherwise call `cs~loadSynsetMap(path)`.
  - `cs~extend(name, parentName)` adds a concept another program coined, under one Boston knows, for that store only.
- **`reader~readObservations(sentence)`.** sentence is any ordered collection (DO ... OVER). Each item answers `~string`, the word as written, and may answer:
  - `~concept`: a Concept, a source name, an `oewn:` id, or any object answering `~id`, with `~parent` if Boston does not know it;
  - `~senses`: objects answering `~concept` and `~probability`.
  A chosen sense narrows the parse at its word. It never bypasses the parse, and a narrower choice than the lexicon's (tf:skirmish under battle) is carried into the reading. Ranked senses: the likelier first. A choice no sense agrees with, or an unknown concept with no known parent: the word is kept, the sentence is unread, and a note says why. Returns a Directory:
  - PROPS: each proposition with HEADS, item indexes for the verb and each role, matched by concept;
  - UNREAD: FROM, TO, TEXT;
  - NOTES: ITEM, WORD, TEXT.
  Entities and propositions stay in the Reader between calls.
- **Other Reader methods.**
  - `reader~observeConcept(c)`: a concept present in the scene, with no words. Today it decides a sense that depends on what is present ("bank" by water is a river bank).
  - `reader~cast(name)`: a person's name for the session.
  - `reader~check`: the story rules over everything read; returns the findings.
- **wordnet/senses.src.** Senses beyond the first, imported too (lemma|pos|rank). The first stays the default reading. The first entry is engagement 3, betrothal; engagement 1, battle, is the default.
- observations/words.txt is the word sample the observation tests need (last in wordnet/reimport.sh).
- New test: observations (tests/check_observations.sh, 43 checks). It covers:
  - concept objects;
  - both engagements, by name, by synset id and by ranked senses;
  - a choice the lexicon contradicts;
  - a coined concept with and without a known parent;
  - water observed before "bank";
  - Topic Follower's `do o over sentence; say o ' - ' o~concept` example.
- Fixed: tests/run_stories.sh read story_gorgon twice (my v0.39 edit).
- Not yet: UNREAD gives the whole sentence as its span, not the unread words' items. HEADS are matched by concept, so two items with the same concept take the first.

New in v0.39 (Claude (Opus 5.5)): Gemini's data-centre story (story_gorgon: Pippa, Gorgon the Giant GPU, Nelly the NPU and Ned, sharing the Shared Memory Space).
- Its words come from WordNet (story_gorgon is last in wordnet/reimport.sh). Before the import: 3 propositions, 54 lines unread. Now: 10 propositions, 43 lines unread, 0 findings. Gemini planted no contradiction that I found, so 0 is the expected count.
- A dash written between two words with no spaces ("Space—a", — or –) is read as a comma. A dash with spaces round it stays: in the Ukrainian orders it is the copula ("ваша зона — circular quay"), which the order cases caught. A hyphen ("crystal-clear") stays in the word.
- boomed, rumbled and cheered are speech verbs (hand concepts boom-say, rumble-say and cheer-say, under say). laughed is a speech tag only before its speaker ('"Ha!" laughed Gorgon'), so "Pip laughed." stays narration.
- A speech tag whose speaker cannot be read ('cheered the other GPUs') leaves the speaker unknown. Before, the quote went to the last speaker.
- "That makes complete sense": "that" followed by a plural is the pronoun, not a determiner ("that makes", the brands). The sentence is now unread, where before it was said back as "The makes complete sense". It stays unread for two reasons: "Sense" is capitalised and not imported, and "that" refers to Pippa's argument, which the reader cannot point to.
- A word straight after the, a or an is not taken as the first verb when a sentence is split at "and" + verb. "In the middle sat the Shared Memory Space ... pick them up and carry them home" was split into a broken "in the carry them home". The same fix reads Grok's Pippa better: "The moon was thin and pale" and "the night air was chilly and damp" are whole.
- Still open, from this story: capitals in mid-sentence. "Memory", "Space", "Clearing", "Rules", "Engagement", "Seal" and "Sense" are not imported from WordNet, so each becomes a person. I tried importing such words when a cast list is given. It cost orders/harbour its place "Blues Point Tower", because "blues" became a word and the run no longer read as a name. So it is reverted: a title ("the Shared Memory Space") and a place name ("Blues Point Tower") are both capitalised runs of ordinary words, and the reader needs a rule that tells them apart. Also open: "The fire grew humming" (Pippa) is a wrong reading of "the fire caught and grew, humming softly"; it was unread before. Speech with one unread clause is held back whole, so Nelly's "we work quietly at five watts" is neither a fact nor her claim yet. Postposed tags with a trailing clause ("boomed Gorgon the Giant GPU, revving his fans") read the speaker and leave the rest.

New in v0.38 (Claude (Opus 5.5)): COUNT counts only things in the story's world.
- A thing first named in a sentence that only speaks of it is not counted. That covers "She had never carried a green jar" (not), "Only the purple jar could sit on the top shelf" (could), "needed five jars" (a need) and a tally such as "One jar glowed" (a count as subject). Such a thing is marked `hypo` on the entity.
- Grok's Rosie: "All five jars shone" is checked against 4 jars (red, blue, yellow, green), not 8.
- A definite with new words does not join a thing only spoken of. "One lantern glowed. ... The middle lantern hung from a wooden beam" is two lanterns: the tally, and a new middle lantern. Before, the middle lantern joined the tally.
- Grok's Pippa: "All three lanterns shone" is checked against 2 lanterns, the small one and the middle one, and stays a conflict. The third is the green stove, which the story calls a lantern only in that sentence. The count was also 2 in v0.37, but by accident: the tally was counted and the middle lantern was not.
- Still open: "Two matches left." as a count of what remains.

New in v0.37 (Claude (Opus 5.5)): two readings the Barnaby stories needed.
- A list after a preposition is one group: "wound the clock with the brass key, the iron key, and the driftwood key". Each further item must start with a determiner ("the", "a"), and the list must end the phrase, so "in the grass and let the sunlight..." and "with her nose, and the flowerpot moved" are not lists. NEED counts the members of the kind: Gemini's v3 and v4 wind with three of three, so NEED stays quiet, where before it could say nothing.
- Two objects: "Sal gave Barnaby a shrimp" is the shrimp, given to Barnaby (role recipient), for verbs in the new lexicon class `*ditrans` (give, for now; a class line, so it waits for WordNet before import). The second object must start with a determiner. HOLDS counts a gift: the one given to gains and the giver loses, by the number given. The realiser says the recipient before the thing ("Sal gave Barnaby a shrimp"; story7: "Barnaby gave his nose a little sniff", which was unread).
- Barnaby v2: the TIME findings at the bait shop now name "Sal gave Barnaby the shrimp" as the first act in between. Barnaby v4: "Barnaby ate the sweet shrimp" is now the pink shrimp Sal gave him, said "the shrimp".
- Still open from Grok's stories: "Two matches left." as a count of what remains; COUNT counting count statements ("Three jars left", "One jar glowed") as things; a thing named only under "never" counted as real.

New in v0.36 (Claude (Opus 5.5)), from Grok's "Rosie and the Honey Shelves" (`story_rosie`), a story full of contradictions that Gemini read as "dreamlike logic":
- A seventh story rule, NEVER. "She had never carried a green jar" against "Rosie carried a green jar" is a conflict. Only "never" says "not at any time"; "did not" may be about another time, so it is left alone. The reader marks "never" on the proposition.
- Levels of a stack are a slot, like colours: top, middle and bottom (and highest, topmost, uppermost, lowest, bottommost, lowermost). "The lowest shelf" and "the middle shelf" are no longer the top shelf. "high" stays a height, so "the high shelf" may still be the top one. top, middle and bottom are anchored in `wordnet/anchors.src`; listed in the hand lexicon they would hide the WordNet nouns that `*partnoun` names. The superlatives are hand words marked `nosay=yes`: read but never said, so story6 still says "the top fence rail".
- "it" is first the thing the last sentence handled, not a thing named on the way: "She pushed the flowerpot with her nose. It was heavy" is the flowerpot (Pippa: the crate). When that sentence's subject is itself an "it" ("A fat caterpillar chewed a leaf. It left holes"), the subject stays first.
- `tests/run_stories.sh` fails a story with no expected output; it used to pass it silently.
- Rosie: 39 propositions, 9 unread lines, 3 findings: NEVER (the green jar), COUNT ("All five jars shone"; the count it gives, 8, includes count statements such as "Three jars left", so it is right that 5 is wrong but not about how many there are), and SAME? (the green jar and the gone green jar). Not caught: "Only the purple jar could sit on the top shelf" with no purple jar carried; "The yellow jar became the purple jar" (unread after "when"); the pebble that "was now a jar" (unread); "put it on the shelf" after an unread "Underneath lay the blue jar" puts the flowerpot on the shelf.

New in v0.35 (Claude (Opus 5.5)), from Grok's "Pippa and the Greenhouse Lanterns" (`story_pippa`):
- With a cast list beside the story, a word capitalised only where a sentence starts is a name only if the cast lists it. Before, "Scritch!", "Without the green match..." and "Warmth flowed..." made people called Scritch, Without and Warmth, and "she" went to them ("Scritch held the flame to the wick", "Without pushed the crate"). Now every "she" in Pippa's story is Pippa. `wordnet/wn_import.rex` follows the same rule, so "Warmth" is imported as a word. Without a cast list nothing changes.
- The same rule improves older stories. story7 now reads "Footprints!" Barnaby said. Barnaby v1 reads "Instead, there was a note on the door", and "Go fishing" is no longer said by Barnaby's left claw (it is unread: "you" has no one to refer to).
- Grok's words bring base forms the realiser lacked. story9 now says "I did not carry a blue bag" (was "did not carried"). It also says "I heard Liam fire his gun" (was "fired"), which is worse: the story says "heard that Liam fired his gun", a report, and the realiser now says it as something heard happening.
- Pippa: 35 propositions, 32 unread lines, 1 finding: COUNT (conflict) "All three lanterns shone": the story has two lanterns. The third light is the stove, which the story calls "the green stove", though it says "three lanterns".
- Misread, and on the list: "It was heavy" goes to Pippa's nose, not the crate ("it" across sentences). "Two matches left." is read as matches leaving, not as a count of what remains. Unread: "and" joining two verbs ("tumbled from her paw and vanished"), "would", "pat-pat", "Scritch!", "Whoosh!", "every evening".

New in v0.34 (Claude (Opus 5.5)), from Gemini's "Barnaby and the Three Tide Keys, v4" (`story_barnaby4`), a fuller story in paragraphs:
- HOLDS says *unsure* instead of conflict when something between the two counts may have changed it. That is either a sentence, or the unread part of one, that names the kind being counted ("Barnaby pulled, and the driftwood key stayed in the clock": the part after "and" is unread), or a gain of a thing not known to have been away ("took the driftwood key from the clock" when nothing read said the key had gone). The finding lists what may have changed the count.
- The reader records where each unread sentence falls among the propositions (`unreadAt`, placed after every narrated sentence), so a rule can see an unread sentence between two it compares.
- v4: 68 propositions, 14 unread lines, 0 conflicts, 2 unsure key counts. Both come from the unread "the driftwood key stayed in the clock".
- Barnaby v1's planted "four keys" is now unsure, not conflict: "he wound the clock twelve turns clockwise with the iron key" lies between, unread, and names a key. Winding does not change the count, but Boston Crab cannot tell that from words it did not read.
- Still unread in v4: lists after "with", "gave Barnaby a pink shrimp" (two objects), "S, and S2" sentences, "worried about", "mending nets", "rose and fell twice every day".

New in v0.33 (Claude (Opus 5.5)), from Gemini's "Barnaby and the Three Tide Keys, v3" (`story_barnaby3`), written to pass:
- v0.31 and v0.32 gave v3 two false HOLDS conflicts. "Barnaby left the driftwood key in the clock" was read as leaving, not as putting down. Now leaving a thing somewhere (a patient and a place it is left in) takes it out of the agent's hands; "left the lighthouse" is still leaving a place. The TIME and ACCESS rules count it as an act, not a departure.
- "for Wednesday, when Barnaby was hungry": a comma may stand between the time and "when".
- v3 now gives 0 conflicts and two consistent key counts. Sal's claim that Barnaby was hungry on Wednesday matches the narration, so WHEN stays quiet. `story_barnaby3` is the test that the rules stay quiet when nothing is wrong.
- Still unread in v3: "wound the clock with the brass key, the iron key, and the driftwood key" (a list after "with") and "Sal gave Barnaby a shrimp" (two objects). Until the list reads, NEED cannot confirm three of three; it says nothing rather than guess.
- Fixed: `Reader~module_lastChanged` (the instance method) still said 2026-12-03 in v0.31 and v0.32, while the class method said 2026-12-04. The module-version test now fails when a class's class and instance methods disagree.

New in v0.32 (Claude (Opus 5.5)): a sixth story rule, ACCESS. It came from a frontier LLM's review of Barnaby v2, relayed by Tom Dyer. The review's suggested fix had Barnaby take the driftwood key out of the clock before opening the lighthouse door.
- A door is whatever is opened, closed or locked, and it belongs to the place the agent last arrived at. A thing is inside that place when it is worked on there while the door is open (winding the clock). A carried thing (a key) never is.
- Working on a thing inside while the door is locked or closed is a conflict. So is opening a door that is already open.
- Rules ("Only the brass key opened the door") and habits ("every morning") change no door.
- New story `story_access` (Claude (Opus 5.5)) is the rule's own test: a key put in the clock behind a locked door, and a door opened twice. It finds both.
- Barnaby v2 gains one finding. On Thursday Barnaby opens the lighthouse door, but on Wednesday he opened it and never locked or closed it. So on Thursday it was already open, and taking the key from the clock first was not blocked. The review's fix has the same open door, so ACCESS finds no reaching-in fault there either: the fault Claude (Opus 5.5) first named in the review's fix is not one, by the story's own sentences.

New in v0.31 (Claude (Opus 5.5)): five rules over a whole story, in `story_rules.cls`, run once the story is read. Meta AI wrote "Barnaby and the Three Tide Keys, v2" to separate reading from reasoning, and named the rules Boston Crab needed. v2 went from 0 findings to 13, and all five planted faults are found:
- HOLDS, holdings persist across sentences: "Barnaby had three keys" starts a count. An act whose rule in `rules.src` gives the agent the thing (`patient.holder<-agent`) adds to it, and one that takes it away (`patient.holder<-none`) subtracts. The next "had N keys" is checked against the count. A gain counts only when the thing is known not to have been his ("took the iron key" may be from his own claw). Putting a thing in his own hand or claw keeps it. New rule `^take`.
- NEED, need against used: "needed three keys to wind the tide clock" against "wound the clock with two keys". Sentences in a row about one act count as one act.
- ONLY, only is exclusive: "Only the brass key opened the lighthouse door" is now marked (`only` was dropped). Opening it with something else conflicts, and so does opening it with nothing said while the opener is known not to have the brass key. "had no brass key" is read as "did not have the brass key", where v0.30 left it unread.
- TIME, an action takes time: arriving and leaving at the same minute with an act in between (thanking Sal, winding the clock) conflicts. Having and being are states, not acts.
- WHEN: "for Tuesday when Barnaby was hungry" is read as the claim "Barnaby was hungry", with the time Tuesday. In speech the claim is stored and the words before the time are listed as unread. A claim narrated only at other times ("hungry on Wednesday") is *unsupported*, not false (open world). A claim narrated as not so at that time is a conflict.
- Findings of type RULE: `RULE (verdict) sentence - why`. The "why" names the sentences it rests on.
- v2 also shows two faults Meta AI did not plant, both carried over from the first version. On Wednesday he has three keys, then two with nothing in between. At home on Wednesday he has two keys after putting one of the two in the clock.
- v1 gains three TIME findings (arriving and leaving the lighthouse at 6:40am) and three HOLDS findings. One HOLDS finding is wrong, because of a reading fault, not a rule: "He took it out" reads "it" as the door, so the driftwood key never comes back.
- `compile.rex` before-import: `rules.src` lines wait for WordNet like class lines (`^take` is a WordNet concept).
- Barnaby v2 is in the scramble test: the rules do not depend on concept numbers.

New in v0.30 (Claude (Opus 5.5)), vocabulary fed from Meta AI's story "Barnaby and the Three Tide Keys":
- `story_barnaby` (the story as written) and `story_barnaby2` (Meta AI's v2, the same five faults in plain sentences) are new stories. Their expected output is today's reading, kept as a baseline, not a target. v1: 59 propositions, 39 unread lines (69 before v0.30), 0 findings. v2: 64 propositions, 4 unread, 0 findings. Meta AI planted five faults in v2: three keys needed and two used; a locked door opened with no brass key; zero minutes at the bait shop and the lighthouse; the wrong hungry day; three keys becoming four with no new key. v2 reads almost whole, so finding none of them is a reasoning gap, not a reading one.
- Clock times written without a space read like "3:15 pm": "6:00am" is "6:00 am" (`am` is now a clock mark too).
- Monday to Sunday (only Tuesday was known).
- A left and a right claw are two things: `left claw` and `right claw` are nouns of their own (concepts left-claw and right-claw, under claw). "left" alone stays the past of leave ("he left Pier 4").
- "Barnaby had no shrimp" is read as not having one. It was read as having one: "no" before an object was dropped. "Barnaby had no brass key" is left unread, because a "no" phrase refers to a kind and cannot keep "brass". Read as "no key", it would say something the story does not.
- `story_barnaby` and `story_barnaby2` are imported last in `wordnet/reimport.sh`. Importing them earlier renamed WordNet glosses that class lines name (search~01318273-v), and the final compile stopped. New stories go at the end.
- `wordnet/check_reimport.sh` passes: a fresh import makes the shipped WordNet files.

New in v0.29 (Claude (Opus 5.5)): the imported vocabulary can be rebuilt from nothing, and what is shipped is what a rebuild makes.
- The fault: `wordnet/reimport.sh` empties the WordNet files and compiles before importing. That compile has failed since v0.14. Class lines such as `*light|lightclass|^conduct|` and Ukrainian words such as `пілон|nm|=pylon` name concepts that only WordNet supplies. `reimport.sh` hid the failure (`>/dev/null`). The imports then ran on whatever `lexicon.words` the last full compile had left, so the shipped vocabulary depended on files that are not shipped.
- `compile.rex . before-import`: a class line whose member is not there yet, or a Ukrainian line whose English word is not there yet, is left out and counted; anything else unknown is still an error. Without `before-import` every unknown concept is an error, as before.
- `reimport.sh` compiles with `before-import` before and between imports, stops on any failure, and ends with a strict compile.
- `wordnet/wn_import.rex`: a form of a word (standing, acorns) keeps the hand concept only when its stem is in the hand lexicon `lexicon.src`. Before, any word already in `lexicon.words` counted, including words an earlier import had brought, so the result depended on import order.
- v0.28's hand base forms stand, walk, throw and sink are removed (Mara uses only the -s and past forms). "stand" made "standing" in story9 the hand verb alone and cost it the adjective. "count" stays: the reader finds the count concept through it.
- New test "before-import" (`tests/check_before_import.sh`): the first compile of a re-import works, and a strict compile still refuses those lines. No WordNet database needed.
- New check `wordnet/check_reimport.sh` (bash, needs `wordnet/oewn.db`, so not an Autobuild test): rebuilds the WordNet files from nothing in a copy and compares them with the shipped ones. PASS for v0.29: the same lines. The shipped `lexicon_wn.src` is that rebuild (same lines as v0.28, in import order).
- The WordNet database for this check was rebuilt from Open English WordNet 2025 JSON with `wordnet/build_oewn.rex` and `wordnet/load_sql.rex`, through the Rexx/SQL backend built by `packages/oorexx_rexxsql_backend_v0.1/tools/build_rexxsql.sh`.

New in v0.28 (Meta Muse's work, built on v0.24 and sent as boston-crab-muse-changes-v0.25.zip; reviewed and integrated onto v0.27 by Claude (Opus 5.5)):
- New story `story_mara`, "Mara and the Five Stones", by Meta AI. It reads with no findings and one unread line ("where are the other stones?", a question in speech, as story7's questions are).
- D1 (Meta Muse): inline speech, "Sam says: I see three stones on the bank.", is read as Sam's words (`speakInline`). A claim about where something is is no longer checked, so not found false, when the location of the thing claimed is unknown: unknown is not false.
- D2 (Meta Muse): a bare list of numbers ("One, two, three.") belongs to the count just before it. The graph says `counted=3`, and a list that does not end in its own length gives a COUNT finding.
- D3 (Meta Muse): a mass noun after "is" is the substance ("The bank is mud"; `mass=yes` on mud), and "on the mud" still reads as a noun.
- D4 (Meta Muse): "is called Sam" names the thing ("The boy is called Sam").
- D6 (Meta Muse): `nounSense` picks the sense of a noun that is part of something in the scene: "bank" is a river bank (`river-bank`, part of a body of water) when a river is in the scene, and a bank-building otherwise (story9's bank is still the building).
- D7 (Meta Muse): past forms for the realiser (came, counted, sank).
- `vocab_probe.rex` (Meta Muse): turns a story's unread lines into a worklist of proposed words. It proposes only and never changes a lexicon.
- Changed in review (Claude (Opus 5.5)): Muse's Mara words were appended to compiled `.words` files under compiled concept numbers (C.2033 and on), and `tests/run_stories.sh` re-applied them. Compiled numbers move whenever a hand concept is added (Muse found this). They are now in `concepts.src` and `lexicon.src` by name: river, girl, boy, hand, sink and count are hand concepts, and the verb forms point at hand concepts (posture, walk, throw, put, look, come, move, hold). The base form "hold" is left to WordNet as before: as the hand concept hold (grasp) it turned SLAM 450's "hold near the base" into grasping. `story_mara` is not in `wordnet/reimport.sh`: importing it brought noun senses of "goes" (the game) and "sinks" (the fixture) that made "the stone sinks" a noun phrase.
- Changed in review: river-bank hung off WordNet's shore, and `mud|noun|^mud|mass=yes` pointed at WordNet's mud. A build from empty WordNet files then fails its first compile (v0.17's fault again). Body of water, shore, mud and rock are now hand concepts, anchored in `wordnet/anchors.src` so WordNet's words for them land on the hand concepts ("stones" is rock, as Muse had it).
- Changed in review: "her right hand" is one noun, `right hand` (the hand). A plain adjective "right" made story1's "landed right on Barnaby's nose" a landing whose result was the right side. So Mara's first throw is said back as "in her hand", where Muse's baseline said "in her right hand".
- Changed in review: the count check compares numbers (`\=`), not strings (`\==`).
- Not taken: Muse's `story_mara/mara_additions.txt`, `concepts_add.txt` and `lexicon_add.txt`, and the step in `run_stories.sh` that appended them.

New in v0.27 (ALCHEMYFETCH's five readings, REQ-00003421, sent by the ALCHEMYFETCH chat (Claude (Opus 5.5)); case `orders/fetch2`):
- "Fetch the README" with the ooRexx, NetRexx and BSF4ooRexx READMEs in the situation is AMBIGUOUS and lists them (v0.21 said CLEAR; v0.26 said UNKNOWN NAME). A name that is the end of longer names means one of them: one such name is that thing, two or more are AMBIGUOUS, and the recipient's view decides as for "the" (NOT VISIBLE, MEANS DIFFERENT THINGS).
- A name with a digit inside it is a name: "BSF4ooRexx", "Win32". The situation line "The BSF4ooRexx README was on SourceForge." is read, and "Fetch the BSF4ooRexx README." is CLEAR.
- "Read me X", "get me X", "fetch me X" (and "us") read as "read X": me says who it is for.
- A Message section gives `kind|n|message` in orders.words, after its `order|n|...` line. The `order|` line is kept, so SLAM 450's reader is unchanged; a section headed Order has no kind line.
- A passive after "was": "The README was updated yesterday." is the act update, done to the README (part verb update; was "unread copula"). Words added to `orders/order_vocab.txt` and imported from WordNet: updated, yesterday, today.
- Not reproduced: "X was at https://..." silently unread. Both such lines in `orders/fetch2` are read, in v0.26 too. ALCHEMYFETCH is asked for the line that failed.
- Every class answers `~module_version` and `~module_lastChanged` (Alchemy rule; Reader, ConceptStore, Lexicon, Entity, Rule, Realiser, WordStore and QA lacked them). New test "module-version" (`tests/check_module_version.rex`) fails if any class in the package's own files lacks either.

New in v0.26: P5 narrowed (correction from Tom Dyer: RESULT is safe Rexx as a scratch value, gone at the next call). v0.25 flagged every assignment to RESULT. Now P5 flags only the trap: a value put in RESULT, then a CALL or a message sent as an instruction (`obj~msg`, which also sets RESULT), then RESULT read, with nothing setting it again in between. A scratch value read before the next CALL, and RESULT read just after its own CALL, are not flagged. The finding names the line the value was put there and the line of the CALL. `tests/check_checker.rex`: 13 checks; no P5 findings in 163 files of Reasoned Thought, Legal Effect, Heel Turn and Maths.

New in v0.25: pitfall P5, RESULT kept as a variable (rule from Tom Dyer). `Result = this~that(thing)`, then `call mycall(.true)`, then `say result`: every CALL sets RESULT to what the routine returned, or drops it when nothing is returned, and names ignore case, so the value is gone. P5 flags RESULT assigned, or as a use arg, parse, expose or loop target. Reading RESULT just after a CALL is what it is for and is not flagged. No automatic fix: it needs a new name. In `RexxPitfallChecker` (module_version 0.25), `tests/rexx_pitfalls.rex`, `tests/check_checker.rex` (13 checks) and `tests/pitfall_cases`; `tests/check_pitfalls.sh` now expects 5 traps in bad.rex. Boston Crab's own sources have none.

New in v0.24: the pitfall checks are a class, `RexxPitfallChecker` (`tests/PitfallChecker.cls`), so an editor can ask them too: `check(lines)` answers `RexxPitfall` objects (rule, line, column, text, the names, and for P1 and P2 where a fix goes), `fix(lines, pitfall)` answers the lines fixed, `report(file, lines)` the lint's own lines. `tests/rexx_pitfalls.rex` is now its command and prints exactly as before (test "rexx-pitfalls" unchanged). `tests/check_checker.rex` (test "pitfall-checker") checks the class: 11 checks, the fixes, a `::RESOURCE` with its own END marker, `module_version`. The ooDialog Designer and the ooRexx Object Editor use it as their first plugin, and their code assistance plugin checks every proposal with it before it can be applied. (A v0.23 carrying this was refused by Autobuild: v0.23 had already been published without it.)

New in v0.23: the pitfall lint no longer reads the text of a `::RESOURCE` block (data up to `::END`, or the block's own END marker) as code. It reported three false P3 hits ("Edit" and "EDIT") in ooDialog Designer, found by its chat (Claude (Opus 5.5)). `tests/pitfall_cases/good.rex` now holds two such blocks.

New in v0.22: `tests/rexx_pitfalls.rex`, an ooRexx lint run first (test "rexx-pitfalls"), for the traps that reached test runs in v0.13-v0.21:
- P1 a string followed at once by "(" is a routine call (`'"'(x)`, v0.21);
- P2 a string followed at once by x or b is a hex/binary literal (`'text'x`);
- P3 names that differ only in case are one variable (`uNp`/`unP`, the v0.14 crash in SLAM 450's race);
- P4 a loop variable that overwrites a "use arg" name (`en` in compile.rex, v0.20).
`tests/check_pitfalls.sh` also proves the lint still finds all four in `tests/pitfall_cases/bad.rex` and passes `good.rex`. No change to what Boston Crab reads.

New in v0.21 (fetch requests, for ALCHEMYFETCH as designed in the "Browser control for ChatGPT coordination" chat; case `orders/fetch`):
- A URL is one token, as written, and a reference that is CLEAR as itself, like a grid reference: orders.words gives writer and reader `url <the URL>`. Whether it may be fetched is the rules of engagement's question (Legal Effect), not the reader's. "The file at https://..." is that URL.
- Fetch words: fetch, read, get, download, retrieve; document, page, file, release notes, repository, archive, manual, guide, changelog, licence, website, version, latest.
- Names as documents use them: "the README" (the before a name that is no word), "ooRexx" (a capital inside a word), "ooRexx 5.1" (a version number after a name), all-capital names (README, NATO) unless the word is in the dictionary (HUGE stays emphasis). A name modifier fits a longer name it begins: "the ooRexx release notes" fits "the ooRexx 5.1 release notes"; "the latest ooRexx release notes" picks the one the situation calls latest ("... were latest.").
- Names are said back as written ("ooRexx", "README", "KLM"; was "Klm"), and descriptions put adjectives, then names, then kind words before the noun without a stray "and" ("the latest ooRexx 5.1 release notes").
- A dot between digits stays in the number ("5.1").

New in v0.20:
- Ukrainian nouns are declined from a stem by class, as adjectives already were (compile.rex, the standard tables): `nm` masculine hard (пілон, g= а or у for the genitive), `nf` feminine -а (зона; к г х become ц з с before і: ділянці), `nfi` feminine -ія (позиція), `nn` neuter -я (завдання), `nne` neuter -е (поле); `gpl=` where the genitive plural cannot be made by rule (ділянок). 42 nouns moved to stems; irregular ones (міст, мосту) stay listed. Ukrainian forms read: 975 (was about 400).
- `tests/check_uk_forms.sh` (test "uk-forms"): the 226 forms listed by hand up to v0.19, mostly from SLAM 450 commanders' orders, must all still be read. It caught a fault while this was built: a Cyrillic letter is two bytes in UTF-8, so the к→ц rule first looked at half a letter.
- `say|n|i|uk|writer|reader` in orders.words, after each ref of a Ukrainian order: the same things said in Ukrainian, in the nominative, for read-backs: "північно-східний пілон" (northeast pylon, made from north and east via concepts.src within=), "східний причал", "червоні маркери"; names as written ("Observatory Hill"); - where a thing has no Ukrainian words yet. Adjective nominatives now carry their gender (case=nom;gen=m/f/n), so the adjective agrees with the noun.

New in v0.19 (SLAM 450 v0.98's report; case `orders/slam450_v098`):
- Build fix: v0.18 failed to compile when an import ran before the first compile, the order SLAM's check uses. Cause: the package carried a stale `wordnet/wn_map.words` (the v0.17 map, which says "drone" was imported; v0.18 pins drone by hand and has no such concept). The package build now ships the current map, and `tests/check_wn_map.sh` (test "wn-map") fails if the map names any concept the concept files do not define. Import-first on a fresh copy compiles.
- "Не" negates the word after it, not the whole part. Before the command it forbids it ("не кружляйте", how `not`); before another verb it says how: "кружляйте над ним, не зупиняючись" (circle over it without stopping) is circle, how `without stop`.
- The thing a Ukrainian command acts on must be in the situation, as with "the": "уникайте ворожих дронів" (avoid the hostile drones) now finds Crimson and Scarlet, as the English does; the singular "ворожого дрона" is AMBIGUOUS between them. Search verbs are the exception (`*searchverb`: search, find, look, survey, scan): what is searched for may not be known yet.
- Ukrainian adjective stems now take the English adjective's concept. They took the first entry of any part of speech, so "ворожий" meant "a hostile" (the noun) and never matched "hostile drones".
- "The adjacent water" (прилеглу акваторію) is still always-there water: a description does not make it a new thing, only a value (a colour) would.
- A cast name is a name even when it is also a word: "Scarlet was a hostile drone" no longer reads Scarlet as the colour.

New in v0.18 (Red's unread words from SLAM 450's second race; case `orders/slam450_race2`):
- Words added: кружляйте (circle), зупиняючись (stopping), перейдіть (move), продовжуйте (continue), почніть (begin), переключіться (switch), сектор (sector), секунд (seconds), широкий (wide), поблизу (near), підтверджено/знайдено/заявлена (confirmed/found/claimed), якщо (if), або (or), через (after), and the small words.
- Conditions are not orders. "Якщо ціль знайдено, підтверджено або заявлена, повертайтеся ближче до неї" (if the target is found, confirmed or claimed, return closer to it) was three actions (find, confirm, return); now it is one part, verb return, how `if`. In Ukrainian only a command (form=imp) starts a part, and words with no command of their own belong to the command after them. English is unchanged ("fly to ... and hold ..." is still two parts).
- Begin and continue are general verbs: "почніть широкий обліт" (begin a wide orbit) has action orbit, "продовжуйте пошук" action search.
- Filler: ну, ось, ага, так are read and carry nothing. блін and блять (frustration) give `tone|n|frustration|1` in orders.words, `extreme frustration` when said twice or more; never an order.
- Build fix: v0.17's drone and pallet pins hung off WordNet concepts, so a rebuild from scratch (wordnet/reimport.sh) failed its first compile and imported nothing. aircraft is now a hand-built concept anchored in wordnet/anchors.src, and pallet-platform hangs off thing.

New in v0.17 (SLAM 450 v0.97's report; case `orders/slam450_v097`):
- The important one: "Bravo, відскануйте територію між піддонами" (scan the area between the pallets) checked CLEAR with no pallets in the situation, while the English gave NO REFERENT. Cause: v0.13's rule that a Ukrainian noun phrase of a kind the situation lacks is something new. That holds for what is searched for, not for what one steers by. Now a concrete thing right after a place word (між between, біля near, до to, від from, навколо around, над over, на on, у/в in, під under, з from; `place=yes` in lexicon_uk.src) must be in the situation, as "the" requires in English. Abstract things (`*abstract`: acts, events, properties: "від контакту", from contact) are not.
- Part and region nouns (area, territory, zone, region, summit, top; `*partnoun`): "територію між піддонами", "the area between the pallets", check the pallets, not the area.
- Always-there things (`*ambient`: water, sky, air, ground, shoreline): "на воді", "the water", CLEAR with no line in the situation.
- "return to base" (no article after a place word) and "до base" / "до бази" check the base.
- Sense pins: a drone is an aircraft (not a bee), a pallet a platform (not a palette).
- Forms added: пілонами, пілонах, пілонам; база in every case.

New in v0.16 (the unread words from Red's 52 orders in SLAM 450's race; case `orders/slam450_red`):
- About 70 Ukrainian words added from that list: verbs such as обстежте (survey), перевірте (check), чекайте (wait), зупиніться (stop), знижуйтесь (descend), повертайтеся (return), відскануйте (scan), зафіксуйте (log); nouns such as маркер (marker), ділянка (area), вершина (summit), відстань (distance), піддон (pallet); червоний (red) and five more adjective stems; and the small words.
- Negation: "не знижуйтесь" (do not descend) and "do not descend" put `not` in the part's how field in orders.words, so the act is not taken as an order to do it.
- A number ("350 м") is read, and an English word inside a Ukrainian order ("до base") is read as English.
- "The red marker" when the situation has only a group of red markers is AMBIGUOUS: one of them, which one not said (was NO REFERENT).
- A missing noun is supplied only for a value ("до західного", to the western one), so "будьте обережні" (be careful) is no longer "the careful markers".
- "відсканujte" (written half in Latin letters by the commander) stays unread, as it should.

New in v0.15 (SLAM 450 v0.95 live race, seed 1, Red commanding in Ukrainian; case `orders/slam450_race`):
- Crash fixed: a Latin-script phrase with a noun inside a Ukrainian order ("починаючи з Walsh Bay wharves") failed in ukCheck. Cause: ooRexx variable names ignore case, so `unP` in ukNP was the same variable as `uNp` in ukCheck and overwrote it. Renamed; the checker has been scanned for any other pair of names differing only in case (none).
- One order that fails inside Boston Crab no longer stops the batch: it is reported NOT CHECKED with the error, orders.words gets `fail|n|reason` and `end|n|NOT CHECKED`, and the next order is checked.
- Grid references ("E -423 N -402", either order, Cyrillic Е/Н too) are places: CLEAR, the same place for everyone; orders.words gives writer and reader `grid E <east> N <north>`.
- Ukrainian adjectives are declined from a stem with the standard ending tables (`західн|adjhard|=west`, `верхн|adjsoft|=upper`), so every case and number is read. Nouns are still listed form by form.
- Words added: обшукуйте, уникайте (avoid), утримуйтесь (refrain), відведіть (withdraw), повідомте, починаючи, летіть, патрулюйте, частина, поле, дрон, позиція, ціль, висота and others; ворожий (hostile), дружній, лівий, правий.
- Part nouns (part, side, edge, half, end, section; `*partnoun`): "західну частину поля", "the west part of the field" is not itself checked; the field is. In English, "the field" with no field in the situation is NO REFERENT; in Ukrainian, with no article, "поля" is then read as new. A situation that names the race field lets both check it.
- A gerund ("починаючи з", starting from) continues the same order part.

New in v0.14 (gaps found by SLAM 450 v0.94 running the Ukrainian exchange, reported by its Claude (Opus 5.5) chat; case `orders/slam450_gaps`):
- `out/orders.words`: the report for programs. One fact a line, fields split by |: `order|n|from|to|words`, `part|n|i|verb|action|how|words`, `ref|n|i|verdict|words|writer|reader`, `end|n|verdict`. Verb, action and how are concept names, the same for English and Ukrainian. A general verb (conduct, perform, work, do: `*light` in lexicon.src) takes its action from the act named after it ("conduct a search", "вести пошук": search). Each reference says which part it is in, so "fly to the pylon and hold near the base" gives each part its own action and references.
- The situation sentences the reader could not read are listed first ("Situation not read"), so a judgment that rests on them is not taken on trust. The Light Brigade cases now show one ("taking the British guns from the redoubts"), which was always unread and never said.
- A partial name match must end in the same word: "Sydney Opera House" is the Opera House and "Lord Raglan" is Raglan, but "Blues Tower" is never a place called "Blues".
- A plural takes single things only when no group fits: "the Circular Quay wharves" is the group, not also the east wharf at Circular Quay.
- A noun before a noun says which kind: "the finger wharves" are not "the ferry wharves" (two kind words clash, as two slot values do). Adjectives still add ("the soft leaf").
- A capitalised word and a number are a name: "Wharf 3", "Gate 12".
- "обліт" (a fly-around) is the act of orbiting, not an orbit's path: `=orbit:verb` in lexicon_uk.src picks the English word's concept of that part of speech. "Проти годинникової стрілки" (anticlockwise) added.
- Order parts in Ukrainian are split at "та/і/й" or a comma before a verb.
- Not reproduced here: "Blues Tower" passing in an `# Order` section, and "Scarlet was near Blues Point Tower" unread. Both read correctly with v0.13 and v0.14; with the unread list above, SLAM 450's own situation will show which of its sentences are not read.

New in v0.13: Ukrainian orders (Tom Dyer's Sydney search exchange; case `orders/harbour_uk`). The situation is in English and the orders and readbacks in Ukrainian; the checker compares concepts and never notices which language either is in.
- `lexicon_uk.src` lists Ukrainian word forms against the concept an English word has ("пілон|noun|=pylon|num=sg;case=acc"). `compile.rex` resolves `=word` from the English lexicons and marks each entry `lang=uk`, so the realiser still reports in English. Every form is listed; no endings are guessed.
- The tokeniser lower-cases Cyrillic (byte by byte in UTF-8), drops «» and bullets, and splits "Alpha:" labels and brackets.
- Ukrainian has no "the". A noun phrase is a reference to check when it names a kind the situation has things of, carries a slot value (північний, north), or is a name. Other noun phrases (пошук, a search; завдання, a task) say what to do, not which thing.
- A noun left out is found: "від східного причалу до західного" (from the east wharf to the west one) and "від східного до західного причалу". "Північний та південний пілони" is the north one and the south one, each checked.
- A bracketed English gloss of the same reference ("(North Pylon)") is not checked twice.
- Compass values fall within others (concepts.src `within=`): "the north pylon" fits the northeast and the northwest pylon, so with both it is AMBIGUOUS. "The north pylons" (plural) names the pair and is CLEAR. Same in English.
- A message to all: "Bravo, ..." is to Bravo until another call sign, "Усім бортам" (to all aircraft) is to all again. A sender's own "Alpha:" label and call sign are skipped.
- Open questions are kept per sender and addressee, for the whole message. "Bravo, завдання прийняв" (task accepted) answering an order with "Blues Tower" in it is ACK DOES NOT RESOLVE.
- An UNKNOWN NAME line names what the writer may have meant: "blues tower ... nearest: Blues Point Tower".
- Not done: Ukrainian clauses are read word by word (every word must be known, or NOT CHECKED lists it), not parsed for who does what; reports are in English only.

New in v0.12 (from SLAM 450's live harbour run with Boston Crab v0.11; case `orders/harbour_names`):
- A name of two or more words before a noun, with no article, is read as one known thing: "Search Walsh Bay wharves" is checked as "the Walsh Bay wharves". Before, it checked only "Walsh" and left "wharves" unread.
- A name before a noun may name the place the thing is at: "the Walsh Bay wharves" means the finger wharves when the situation says "The finger wharves were at Walsh Bay". It still means a thing that carries the name itself ("the Circular Quay wharves").

New in v0.11 (gaps found by SLAM 450 v0.94's Control, second round, reported by its Claude (Opus 5.5) chat):
- "The Circular Quay wharves" is read as a name before a noun, even though "circular" and "quay" are dictionary words. A name of several words is one attribute (`N:circular_quay`), so it is said as one name: "the Circular Quay wharves", never "the Circular and Quay wharves".
- A verb at the start of an order no longer hides the name after it ("Search Observatory Hill" checks Observatory Hill). Only a capital where no sentence starts makes an ordinary word part of a name. `orders/order_vocab.txt` adds the words orders use (search, hold, orbit, patrol, hover and the rest).
- A name the situation does not have is flagged as UNKNOWN NAME. "Lord Raglan" is the Raglan of the situation.
- "The wharf" no longer matches "the Circular Quay wharves": one is not many. A kind said of a group ("the gunners were enemies") still counts.

New in v0.10 (gaps found by SLAM 450 v0.94's Control, reported by its Claude (Opus 5.5) chat; case `orders/harbour`):
- A place phrase after a reference says which one: "the wharf near the station" is the wharf the situation puts near the station.
- A named place in an order is checked too: if the recipient cannot see Blues Point Tower, that is flagged.
- Orders joined with "and" are read part by part ("fly to the station and land near the northeast pylon").
- `sight.words` may carry a `source` line, which the report repeats. Before, it always said "Top Rope Slam".
- Phrases in the report keep their words ("the northeast pylon", not "the pylon").

New in v0.9 (from Tom Dyer's Sydney harbour run, now `story10`):
- Four pylons stay four pylons. "The northwest pylon" is no longer taken as "the northeast pylon", nor the south shore as the north shore. Two values of one slot (compass direction, colour, size, brightness, height) mean two things. A new word of another slot still adds to the same thing ("a green leaf" then "the soft leaf").
- Capitalised ordinary words run together are a place's name: Circular Quay, Opera House, Blues Point Tower. Before, "Circular" lost its "Quay".
- A later mention keeps the words that tell it from a twin ("the south shore", "the west wharf"), and names are said with each word capitalised.

New in v0.8: the order checker can take who-sees-what from a map. It reads Top Rope Slam v0.2's sight lines (`sight.words`), tied to the situation by `bind.words` (`orders/light_brigade_map`). A map CANNOT rules a thing out for that person. SOMETIMES leaves it in, with the count said beside it.

The development history follows (v0.1 to v0.7, under the working name "reader").

## The rule it enforces

Concept ids are opaque (`C.0007`). Each concept has a gloss ("dog") for people, but
the reader never reads it. `scramble_test.rex` proves this: it shuffles every gloss,
reads the story again, and requires the graph, entities, realised English and
findings to be byte-identical. A deliberately planted leak makes the test fail.

## Files

- `concepts.src`: the concept base (gloss | isa | defs). A value isa its slot, e.g. `green` isa `colour`.
- `lexicon.src`: English labels pointing at concepts. Idioms are their own concepts (`see you tomorrow`).
- `rules.src`: what events need and what they change (`land` needs its agent in the air; `set` needs you to be holding the thing).
- `compile.rex`: gives concepts opaque ids and writes the `.words` files the reader loads.
- `reader.cls`: parsing, reference resolution, world tracking, claim and premise checks.
- `realiser.cls`: English from the graph, by reverse lexicon lookup only.
- `read_story.rex`: the driver. It writes `out/reading.json` (v0.46; until v0.45 it also wrote graph.words, entities.words, realised.txt, findings.txt, unread.txt and gloss_view.txt). `rexx reading_view.rex out/reading.json [said|unread|findings|story]` shows it as text.
- `scramble_test.rex`: the non-verbal proof.
- `BostonMcp.cls` (v0.59; v0.74): the MCP broker, `boston.read`, `boston.orders`, `boston.claims` (v0.74) and `boston.lint` through the estate's MCP service.

## Run

```
rexx compile.rex .
rexx read_story.rex . out
rexx reading_view.rex out/reading.json story
rexx scramble_test.rex 42
```

## What it found in Gemini's story

- "He landed on the grass with a bounce": nothing "he" can mean was in the air. Only the leaf was, so the reader takes it as the leaf.
- "Get off my lawn!": the order's premise is false, because Pip was in the tree. Pip's two replies are both true.
- "a yellow leaf on the ground" may be the same leaf Pip threw.

## Limits (v0.1)

- The lexicon and grammar cover this story's constructions only. Anything else goes to `unread.txt`, never a guess.
- The realiser uses the world's final state, so a fact learnt later can show up early, e.g. "his black nose".
- Definite reference may pick a more specific thing: "the ground" resolved to the lawn, so the realiser says "lawn".
- There are 17 roles, not the 10 first proposed. Place needed at/to/from/path, and the story needed purpose, result and about.

## WordNet (v0.3)

The reader learns vocabulary from Open English WordNet 2025 (CC BY 4.0), and only for the words a text uses.

- `wordnet/build_oewn.rex` reads the JSON once, with json.cls (2m38s for 70 MB).
- `wordnet/load_sql.rex` loads the result into SQLite (`oewn.db`, 82s, once) as one transaction of bound inserts. Tables hold senses in rank order, irregular forms, and the links "kind of", similar, attribute and part.
- `wordnet/wordstore.cls` is the only class that talks SQL. It opens the store through the estate's `DatabaseBackendSelector` with provider `REXXSQL-SQLITE` (oorexx_rexxsql_backend_v0.1: Mark Hessling's Rexx/SQL 2.6B3 with the Alchemy patches) and requires `KEYED_LOOKUP_INDEXED`, so selection fails closed if lookups would scan. Every query binds its values. Importing two stories takes 0.6s.
- `wordnet/env.sh` sets `REXX_PATH` and `LD_LIBRARY_PATH` from `ALCHEMY_REPO_ROOT`. `wordnet/lib/librexxsql.so` is built with the backend's own `tools/build_rexxsql.sh`.
- `wordnet/anchors.src` lists the exact WordNet senses where an imported chain stops and joins the hand-built base. "Travel" is `move`, so crawl inherits move's rules. "Cause to move" is not, so carry doesn't.
- `wordnet/wn_import.rex story.txt` finds each unknown word's lemma, from WordNet's forms or regular endings, and takes the first sense for each part of speech. It follows "kind of" up to an anchor and writes `concepts_wn.src` and `lexicon_wn.src`, with the WordNet id and definition beside every concept.
- Names: a capital at a sentence start counts as a name unless WordNet knows the word. Even then, it's a name if a past-tense verb follows directly ("Pip dropped"). A `cast.words` file beside a story declares names outright.

Rebuild the store from the JSON (with `ALCHEMY_REPO_ROOT` set):

```
sh $ALCHEMY_REPO_ROOT/packages/oorexx_rexxsql_backend_v0.1/tools/build_rexxsql.sh wordnet/lib
. wordnet/env.sh
rexx wordnet/build_oewn.rex /path/to/english-wordnet-2025-json wordnet
rexx wordnet/load_sql.rex wordnet
rexx wordnet/wn_import.rex story5/story.txt
rexx compile.rex .
```

## Questions (v0.4)

`qa.rex storydir` reads the story, then `questions.txt` (`Q|question`, `A|option` lines). Each question becomes a concept query: who or what something is, what kind it is, where something was, whether one existed, or what someone did something to. Each option is parsed and checked against the graph. Every answer carries its evidence kind:

- DIRECT: the story states it.
- MEANING: a `qa_rules.src` meaning applied to what the story states. "Lose" means something of yours is said to be gone or was taken. A "thief" is whoever takes something.
- ELIMINATION: the other options never occur, or only as a guess or a denial.
- SCENE: the weakest kind. The option shares a chapter with the question's place, and nothing better exists.

With no support for any option it answers CANNOT TELL. `key.txt` is opened only after every answer is written.

In v0.4, story 7 (ChatGPT's "Mystery of the Missing Nuts") scored 6/6. Since QA moved onto Reasoned Thought (v0.5) the last word no longer wins by recency. v0.5 scored 4 of 6, and v0.6 scores 5 of 6 with 1 CANNOT TELL and no wrong answers (see Inference, below). Questions 1, 2, 5 and 6 are DIRECT, question 3 is MEANING, and question 4 is SCENE: the story never says Molly was found in the bush. On "Was there a thief?" the reader uses the last word on the matter ("No thief," said Barnaby) and lists the earlier contrary claims as earlier.

Dialogue facts are never world facts. Narration changes the world. A quote is stored as a claim with its speaker. A guessed thing ("Maybe a very small elephant?") or a denied one ("Not a dog") is marked, and never counts as present.

## Review by ChatGPT (4 Nov 2026), and what was done

`contrib/chatgpt_sentence_structure/` is ChatGPT's handoff: a conservative sentence splitter that keeps offsets, plus a review of v0.3.2.

- Its scramble-test finding was right. The old test could pass on two empty outputs. `scramble_test.rex` now finds its own folder, fails on any failed run and on missing or empty outputs, checks that the shuffle moved the glosses, and takes a story folder. Three negative controls fail as they should: a missing story, a planted gloss leak and a crashing run.
- Claims are kept apart from facts (its item 5), as described above.
- Pronouns (its item 6) now check gender, number, kind compatibility and subject continuity. An unresolved pronoun makes the sentence unread, in narration and in quotes.
- Full coverage (its item 7): the copula paths now refuse to drop words. "They are lovely sticks" had silently lost "sticks". There is no general coverage mask yet.
- Not yet done: raw-text offsets and the splitter wired in as a structure mode (its items 1 and 8), and clause nodes for and/if/because/that (its item 3).

## Counting (v0.4.1)

This was added for Gemini's twelve-acorn test (story8a is part 1, story8 is both parts).

- Number words and ordinals: "acorn number three", "the sixth acorn", "the final acorn", "near the first". A number named by a character ("That is acorn number one," Pip chattered) labels the thing just handled.
- "All twelve acorns" is every real acorn, checked against twelve. "One of the seven remaining acorns" checks the seven against what remains.
- "Six acorns remained" is a count claim, checked and never turned into six new acorns.
- `^remain|remains-if|loc!~^rel-in@^soil` in rules.src says what "remain" means. Buried is "in something that is in the soil", so an acorn in a hole in the dirt is buried.
- Picking something up needs it not to be buried.
- `qa.rex` answers "How many X remain?" from the same rule.
- A check that fails right after an unread sentence about the same entity is reported as UNSURE, not as a slip.

Fixed on the way:
- `compile.rex` cut glosses at "~", so 122 imported words (for example climb~01925957-v) had pointed at concepts that did not exist since v0.3.
- A definite noun now prefers something of exactly that kind ("the branch" is not the twig).
- Inflected forms of hand words keep the hand concept ("acorns" is "acorn").

## Witness statements (v0.5)

Story 9 is the bank robbery: three witness statements (Liam Carter, Noah Carter, Emma Price) and one official record, the arrest record Tom Dyer asked for.

Reading:
- A heading containing statement or testimony makes the rest of the section that witness's claims (TESTIMONY). A heading containing record makes it a document's narration (DOCUMENTARY). The tier comes from the lexicon (`statement|section|-|tier=TESTIMONY`), not from the code.
- Inside a statement, "I" is the witness and "we" is the party. A person joins the party by going "with" the witness ("Noah came with me", "Liam came with us too"). "All three of us" is checked against the party's size.
- Clock times (3:10, about 3:20 pm), "until", "before" and "after". "There" is the last place named. "My brother, Noah" names Noah and records the relation. "Alone" and "together" are kept.
- "I heard that...", "Liam told me..." and "I told the police that..." keep the reported clause as content and never as fact.
- After an unread sentence in a statement, the next he or she is unread too, because the person it means may be in the sentence that wasn't read. Emma's "He was standing next to me" is unread for this reason.
- "The shop", when only a supermarket has been named, is taken as the supermarket and reported as a SAME? finding. This applies to buildings only, since the dirt and the lawn are different ground.
- Sense pins: WordNet's first sense of "bank" is a slope and of "officer" is military, so the hand lexicon pins both. New anchors: establishment → building, doer → person, female/male → gendered person, crime, steal. The WordNet importer no longer takes heading capitals as evidence of names.

`testimony.rex storydir` weighs the claims with Reasoned Thought. It asks one kind of question: was each named person at each named place, during the window the sources give for that place? Each location claim becomes a ground. The policies are declared in the file, and each ground names the policy that made it:

- ONE-PLACE: a dated claim that someone was at Y rebuts them being at any other place whose window overlaps.
- HEARSAY: binding scope HEARSAY. No location proposition accepts it.
- SELF-SERVING and PARTIALITY: a claim that gives a suspect an alibi is undercut at its own tier when it comes from the suspect himself or from someone with a stated relation to him. Interest attaches to the sentence, so "I was at the supermarket with Emma" is discounted as a whole.
- ACCOMPLICE: a suspect whom a first-hand claim (his own included) puts at the crime place gains by sharing blame. His claims that put others there are undercut.
- IMPEACHMENT: a witness with any claim that rebuts a settled proposition has all their other claims undercut at their own tier.
- AGAINST-INTEREST is a note and never an upgrade (Tom Dyer: an admission lends no weight to the denial beside it).

Suspects are people a source says did, or who deny doing, a crime. Being at the crime place isn't enough. The crime place is found from concepts in the crime class, not from words.

Result on the given case: Liam at the bank is SETTLED by the arrest record. Liam at the supermarket is NO. Emma is IMPEACHED, because her account had Liam at the supermarket at 3:20. Noah at the bank is CANNOT TELL: his brother's word is an accomplice's, his own is self-serving, his girlfriend's is partial and impeached, and the "alone" report is hearsay. `testimony_cases/` holds the case and four variants (no record, the record placing Liam elsewhere, a neutral witness, the record naming Noah), each with its expected verdicts. Claude (Opus 5.5) wrote these variants. Independent adversarial cases from ChatGPT or Tom are still wanted.

The scramble test now also runs `testimony.rex`. Story 9 passes: every gloss scrambled, every verdict identical.

Limits:
- 37 of the story's 73 sentences and quotes are read. The rest are listed in `unread.txt`: names and ages, "because" and "while" clauses, "how ... could have", "none of us", and imperatives with everyone/nobody.
- Times are clock minutes with no am/pm, on one day.
- A place window is the span of dated claims at that place, from any source.
- Degree words ("very") are consumed but not represented.

## Inference (v0.6)

An inference is a ground as strong as its weakest premise. Its binding is INFERRED. It can make an answer assertible, but it never settles one, because QA counts as settling only a live support that is not an inference. Reasoned Thought's combiner itself is unchanged.

The event sequence ChatGPT asked for (story 7, chapter 4) is two rules in `rules.src`:
- `^shake||...;hiding<-agent!^living`: a thing that shakes by itself, not a living shaker, may hide something. The hiding place is kept until the chapter ends.
- `^emerge||agent.loc<-source/from/^rel-in@hidden`: whatever comes into view came from the place stated ("from the hole") or, failing that, from the hiding place. A location set this way carries the props it came from (`loc-inferred-from` in entities.words).
- "It was Molly the mouse" is now read as an identity. The thing just seen (a nose, which is a body part, which is part of an animal) is Molly's, so Molly is where the nose was, with the same trail.
- Q4, "Who did they find in the bush?": Molly the mouse, SUPPORTED (inferred, not settled). The three premises are all narration, so the inference is DOCUMENTARY. The answer quotes the premises as read.
- `qa_cases/` checks that the rule does not fire where it shouldn't: someone else shakes the bush, the appearance is in a different chapter, or the source is stated. Each must give CANNOT TELL. A fourth case with different words and animals must give the inferred answer. Claude (Opus 5.5) wrote these; independent cases are still wanted.

Q6, "Was there a thief?", stays CANNOT TELL, and that is the reasoned position rather than a gap. Pip's "Someone has taken my nuts!" is testimony. Barnaby's explanation ("I think I know what happened... they fell into this log") and his "No thief" are testimony too. The narration never says how the nuts got into the log, and it never identifies the pile as Pip's: only Pip's "My nuts!" does that. So any continuity ground for "no thief" has a testimony premise, and at equal tier the ordinal combiner gives DISPUTED. The key's "No" depends on taking Barnaby's later word over Pip's earlier one, which is the recency override ChatGPT's review ruled out. A story-based continuity check of told movements was written, then removed, because nothing in the stories exercised it.

Also in v0.6:
- WordNet's first sense of "appear" is "seem", so it is pinned to come into view. Base "shake" is pinned to the hand concept.
- A part already belonging to someone is not taken as someone else's ("Pip scratched his head" had become Molly's head).
- A first mention keeps its article ("A little nose appeared"), even when its owner is learnt later.
- `qa.rex` uses the story folder's compiled words when it has them. The scramble test now compares QA answers as well, and story 7 passes with every gloss scrambled.
- Coverage in story 7: 29 of its 133 sentences and quotes are unread. All five of ChatGPT's coverage examples are listed in `unread.txt` with a reason; none is dropped silently.

## Order checks (v0.7)

`rexx order_check.rex dir` reads `# Order — A to B` and `# Message — A to B` sections from where the recipient stands. Orders are never read into the world. Each definite reference is matched by concept against what the writer and the recipient can each identify. That is everything in the situation, less what the situation says that person cannot see: open world, as the reader's preconditions are.

The report gives one of these for each reference:
- CLEAR
- AMBIGUOUS (the recipient can see several things it could mean)
- NOT VISIBLE (the recipient can see nothing it could mean)
- WRITER AMBIGUOUS (it fits several things the writer can see)
- NO REFERENT (neither can see anything it could mean)
- MEANS DIFFERENT THINGS (each sees exactly one, and they differ)

A plain "the cavalry" in an order defaults to what the recipient commands, when the situation says so. Two more checks: "at" with an event ("at takeoff": waiting at the place, or doing it?), and a bare OK or roger that answers a message still holding an open question. Parts the reader cannot parse are listed as NOT CHECKED and are never passed.

Results:
- Raglan's fourth order is flagged in the second sentence. "The guns" fits the British guns in the redoubts and the Russian guns at the valley's end for Raglan. Lucan can see only the Russian guns, so he will take it as those. "The enemy" behaves the same way, and "the front" has no referent for either man.
- Tenerife: "at takeoff" is flagged, and so is the tower's OK.
- Both controls come back with nothing to clarify.
- The scramble test also covers these reports.

Reader changes made for this:
- "The North Valley" is a name with its article.
- A name before a noun says which one ("the KLM aircraft").
- WordNet adjectives that are capitalised (British, Russian, French) are no longer taken as names.
- "The Russian guns" is never merged with "the British guns".
- cast.words is now read by the reader as well as the importer, so all-caps KLM is a name.
- "Could" and "may" are modals.

Next, map reading. Visibility is stated by hand here ("Lucan could not see the British guns"). It should be computed. Gemini produced a terrain model of the North Valley (`orders/light_brigade/north_valley_terrain_gemini.png`), and Tom Dyer prompted it. The model is Gemini's rendering and has not been checked against survey data. Top Rope Slam already reads map pictures and has a height layer (`height_map.rex at`). The plan:
1. Top Rope reads the picture into heights, using the colour bar and masking the labels and arrow.
2. Top Rope gets a sight-line call: observer, eye height, target.
3. order_check takes its "cannot see" facts from that call, at the tier of the map's source.
