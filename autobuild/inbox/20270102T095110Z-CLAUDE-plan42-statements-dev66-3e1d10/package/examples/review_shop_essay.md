# Wick and Wash: reviews that look after themselves

The customer sells candles. People leave reviews. She does not want to read each one before it is shown, and she does not want rude ones or advertisements on the page.

## The review

A new review waits. It is shown or held back, and she can change her mind.

- Make me a class review in the package wickandwash.
- A review has a comment, a writer and a state.
- The comment is text from 1 to 400 letters.
- The writer is text from 1 to 40 letters.
- The state is one of waiting, shown and held back.
- A new review starts with a state of waiting.
- I can show a review. The state becomes shown. Call it show.
- I can hold back a review. The state becomes held back. Call it hold.
- In a show the state must not be shown.
- In a hold the state must not be held back.
- I keep a list of reviews.
- I can add a review to the list.
- The list is kept.
- The newest review comes first.
- I can show the reviews where the state is waiting.
- The title of the screen is Reviews.
- The screen shows the list of reviews.

## The judge

Whether a text is rude needs judgement, so a language model is asked. This is charged, on her own key. Only the comment goes there, and not who wrote it. When the model is not sure, the review waits for her.

- The app uses the known API llm from claude with the model claude-haiku-5-5.
- I can ask the llm about a review. Call it judge.
- The API question of a judge is: Is this comment on a shop's product polite, rude or an advertisement? A bad mark without bad words is polite.
- The API question of a judge sends the comment.
- The API response to a judge is one of polite, rude, advertisement and not sure.
- When the API response to a judge is polite I show the review.
- When the API response to a judge is rude I hold the review.
- When the API response to a judge is advertisement I hold the review.
- The app asks the known API at most 50 times a day.

## Who may do what

- The app needs a log on.
- The accounts are kept in the database.
- Only the owner can judge, show and hold a review.

## What I could not say

- I cannot say: work out the VAT on what she sells.
- I cannot say: the reviews can be read in French with a translation.
- I cannot say: a review is asked about by itself when it comes in.
