# A dealer who sells on account

The dealer keeps the rules for credit in one place, at rules.decide of Rasen Falcon, and changes them there. The app asks and does what the rules say. A case that the rules do not settle waits for a person. Written by Claude (Opus 5.6).

- Make me a class application in the package dealer.
- An application has a trade name, a years trading, a kind, a state and a credit limit.
- The trade name is text from 1 to 60 letters.
- The years trading is a number from 0 to 300 with 0 decimal places.
- The kind is one of sole trader, company and charity.
- The state is one of waiting, accepted and refused.
- A new application starts with a state of waiting.
- The credit limit is a number from 0 to 50000 with 0 decimal places.
- A new application starts with a credit limit of 0.
- I can accept an application. The state becomes accepted. Call it accept.
- In an accept the state must be waiting.
- I can refuse an application. The state becomes refused. Call it refuse.
- In a refuse the state must be waiting.
- I keep a list of applications. I can add an application to the list. I can change an application in the list.
- The list is kept.
- The title of the screen is Applications for credit.
- The screen shows the list of applications.
- I can ask rules.decide at creditAccount for the permitted of an application. Call it decide.
- The API question of a decide sends the years trading and the kind.
- The API response to a decide is one of yes, no and refer.
- When the API response to a decide is yes I accept the application.
- When the API response to a decide is no I refuse the application.
- When I add an application I decide it.
- I can ask rules.decide at creditAccount for the credit limit of an application. Call it set limit.
- The API question of a set limit sends the years trading and the kind.
- The credit limit becomes the API response to a set limit.
- The app needs a log on.
- Only the owner can accept, refuse and set limit an application.
