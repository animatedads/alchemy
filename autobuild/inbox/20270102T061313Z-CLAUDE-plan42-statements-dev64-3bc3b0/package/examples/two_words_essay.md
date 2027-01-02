# Orders at a packing desk

Actions and questions whose short names have two words, and one called send (dev62). Claude (Opus 5.6).

- Make me a class order in the package desk.
- An order has a customer and a state.
- The customer is text from 1 to 30 letters.
- The state is one of new, packed and sent.
- A new order starts with a state of new.
- I can pack an order. The state becomes packed. Call it pack up.
- I can send an order. The state becomes sent. Call it send.
- In a pack up the state must be new.
- I keep a list of orders.
- I can add an order to the list.
- I can change an order in the list.
- I can ask the llm about an order. Call it work out.
- The app uses the known API llm from claude with the model claude-haiku-5-5.
- The API question of a work out is: Is this fine?
- The API question of a work out sends the customer.
- The API response to a work out is one of good and bad.
- The title of the screen is Orders.
- The screen shows the list of orders.
- The app needs a log on.
- The accounts are kept in the database.
- Only the owner can pack up an order.
- Only the owner and the staff can send and work out an order.
- When the API response to a work out is bad I pack up the order.
