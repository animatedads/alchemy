# Wick and Wash reviews

This is the review side of wickandwash. About forty reviews a day arrive after Christmas, some lovely, some crypto adverts, and one man insulting her mum, and she cannot read them all. She wants an AI to put the nice ones up, put the nasty ones to one side rather than binning them so she can look, and leave anything it is not sure about for her. I chose the state words waiting, shown and aside for that. Every review starts waiting. She did not give limits, so I chose up to 1000 letters for what they wrote, stars from 1 to 5 as she said, and up to 60 letters for their name. She should be asked how reviews get into the app in the first place, since she did not say where they are left; for now they are added to the list, and connecting wherever they arrive is still to do.

## Reviews

Newest first, as she asked, and each review remembers when it arrived. The page opens showing only the ones waiting for her, with links to the shown ones and the ones put aside. Nothing is removed, because she said not bin, put to one side.

- Make me a class review in the package wickandwash.
- A review has a words, a stars, a name and a state.
- The words is text from 1 to 1000 letters.
- The stars is a number from 1 to 5 with 0 decimal places.
- The name is text from 1 to 60 letters.
- The state is one of waiting, shown and aside.
- A new review starts with a state of waiting.
- I can publish a review. The state becomes shown. Call it publish.
- I can sideline a review. The state becomes aside. Call it sideline.
- I can put back a review. The state becomes waiting. Call it reconsider.
- In a publish the state must not be shown.
- In a sideline the state must not be aside.
- In a reconsider the state must not be waiting.
- I keep a list of reviews.
- I can add a review to the list.
- I can change a review in the list.
- The list is kept.
- The newest review comes first.
- A review remembers the day and the time it was added.
- The title of the screen is Reviews waiting for you.
- The screen shows the list of reviews.
- Call the words What they wrote on the screen.
- Call the stars Stars out of 5 on the screen.
- I can find a review by the name.
- A review is marked on the screen when the state is waiting.
- The screen shows only the reviews where the state is waiting.
- I can show the reviews where the state is waiting.
- I can show the reviews where the state is shown.
- I can show the reviews where the state is aside.
- After I add a review the screen says Thank you for the kind words.

## The AI reading them

She already pays for Claude, so the app uses Claude, with the model named below. This is charged: each call is charged by Claude on her key, so the button is marked charged and I capped it at 50 calls a day, a little over her forty a day, so it cannot run up a bill overnight. She should be asked whether 50 is the right cap for busy weeks. Only what they wrote and the stars are sent, never their name, because she does not want peoples names sent off to America. The question tells it that adverts and insults count as nasty, not only swearing, and that doubt means not sure. A nice answer publishes the review, a nasty answer puts it aside, and not sure changes nothing, so it stays waiting for her. Anything else that comes back is refused and changes nothing.

- The app uses the known API llm from claude with the model claude-haiku-5-5.
- I can ask the llm about a review. Call it check.
- The API question of a check is: Is this review fit to show on a small candle and soap shop page? Answer nice if it is a genuine review, even a critical one. Answer nasty if it is an advert, spam, a scam, or abusive about a person. Answer not sure when you doubt.
- The API question of a check sends the words and the stars.
- The API response to a check is one of nice, nasty and not sure.
- When the API response to a check is nice I publish the review.
- When the API response to a check is nasty I sideline the review.
- The app asks the known API at most 50 times a day.

## Tax and customs

Orders now come from Ireland and Sweden and she does not know what tax to put on the invoice, and someone in New York wants 200 candles, which brings customs. The app cannot work tax or customs out by itself, so it uses the known services for them. These are charged calls too, charged only when an answer decides something, on her key. The VAT service works out or checks the VAT of an invoice by the rounding rules of an EU state or the UK, which covers Ireland and Sweden. The trade services find the customs code for goods said in plain words, such as candles, and then give duty, bans and licences for a code and a country, which is what the New York order needs. Where these are called from, and what invoice details they are given, is written by hand afterwards, and she should be asked whether she is registered for VAT anywhere, since that changes the answers.

- The app uses the known API vat.invoice.
- The app uses the known API trade.find.
- The app uses the known API trade.details.

## Answering in their own language

She asked whether it could answer people in their own language one day. There is a planned translation service with no address yet, so I have named it; it will be listed as not in the code until it exists, and it will be a charged call when it does. Translating is not the same as writing and sending the answer, which I cannot say below.

- The app uses the known API text.translate.

## Who may do what

Her sister helps out and can look at the reviews, but only she can decide. I used the role names owner for her and helper for her sister. Only the owner can publish, sideline, reconsider or run the AI check, because checking is deciding and it spends her money. The helper can only see. She should be asked whether her sister should also be able to add reviews that arrive by message.

- The app needs a log on.
- The accounts are kept in the database.
- Only the owner and the helper can see a review.
- Only the owner can add and change a review.
- Only the owner can publish and sideline and reconsider and check a review.

## What I cannot say

Only what she asked for that the language and the known services cannot do. The translation service may one day translate words, but nothing here writes a reply to a customer or sends one.

- I cannot say: the app writes an answer to a reviewer in their own language and sends it to them.
- I cannot say: the AI checks every new review by itself without anyone pressing the button.