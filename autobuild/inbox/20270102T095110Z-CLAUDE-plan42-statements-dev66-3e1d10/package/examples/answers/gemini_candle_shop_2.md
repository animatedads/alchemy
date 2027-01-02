# Wick and Wash Starter App Specification

The customer makes candles, soap, and gift sets in their kitchen and sells them via Instagram DMs and Saturday markets. They want to stop double-selling stock, keep historical order values when wax prices rise, block a repeat non-payer, and get nudges on unposted orders.

## Products

The customer wants items with a name, blurb, price, stock count, and category (`candle`, `soap`, or `giftset`), plus staging, closing without deleting history, batch restocking, low-stock markers under 5, and filtering by name or type. I chose the package `wickandwash`, class `item`, price limits from 0 to 999 with 2 decimal places, stock from 0 to 9999, batch restocks from 1 to 500, and a default state of `draft` so new items are not listed until published.

- Make me a class item in the package wickandwash.
- A item has a name, a blurb, a price, a stock, a kind and a listing.
- The name is text from 1 to 80 letters.
- The blurb is text from 0 to 400 letters.
- The price is a number from 0 to 999 with 2 decimal places.
- The stock is a number from 0 to 9999 with 0 decimal places.
- The kind is one of candle, soap and giftset.
- The listing is one of draft, live and retired.
- A new item starts with a stock of 0.
- A new item starts with a listing of draft.
- The batch is a number from 1 to 500 with 0 decimal places.
- I can pour a batch of a item. The stock goes up by the batch. Call it restock.
- I can publish a item. The listing becomes live. Call it publish.
- I can retire a item. The listing becomes retired. Call it retire.
- In a publish the listing must be draft.
- In a retire the listing must not be retired.
- The stock must not go under 0.
- I keep a list of items.
- I can add a item to the list.
- I can change a item in the list.
- I can close a item in the list.
- The screen does not show a closed item.
- The list is kept.
- The list is in the order of the name.
- A item remembers the day and the time it was added.
- The title of the screen is Wick and Wash Items.
- The screen shows the list of items.
- Call the price Price in pounds on the screen.
- Call the stock Stock left on the screen.
- After I add a item the screen says Freshly poured and ready to check.
- I can find a item by the name.
- A item is marked on the screen when the stock is under 5.
- The screen shows only the items where the listing is live.
- I can show the items where the kind is candle.
- I can show the items where the kind is soap.
- The screen shows the total of the stock of the items.

## Customers

The customer wants to track repeat buyers with a name, email, and delivery address, and block a customer who keeps ordering without paying. I chose class `customer` with a `standing` field starting at `active`, plus `block` and `unblock` actions.

- Make me a class customer in the package wickandwash.
- A customer has a full name, an email, an address and a standing.
- The full name is text from 1 to 80 letters.
- The email is text from 3 to 120 letters.
- The address is text from 1 to 240 letters.
- The standing is one of active and blocked.
- A new customer starts with a standing of active.
- I can block a customer. The standing becomes blocked. Call it block.
- I can unblock a customer. The standing becomes active. Call it unblock.
- I keep a list of customers.
- I can add a customer to the list.
- I can change a customer in the list.
- The list is kept.
- The list is in the order of the full name.
- A customer remembers the day and the time it was added.
- The title of the screen is Customers.
- The screen shows the list of customers.
- I can find a customer by the full name.

## Orders

The customer wants orders belonging to a customer, showing newest first with timestamps, preventing posting before payment, nudging after 3 days, pinging on arrival, and showing a cute message. I chose class `order` with `unit price`, `quantity`, and `stage` (`placed`, `paid`, `posted`), computing `line total` as `unit price times quantity`, and using `belongs to` on `customer` with a `standing` check of `active`.

- Make me a class order in the package wickandwash.
- A order has a unit price, a quantity and a stage.
- The unit price is a number from 0 to 999 with 2 decimal places.
- The quantity is a number from 1 to 500 with 0 decimal places.
- The stage is one of placed, paid and posted.
- A new order starts with a stage of placed.
- The line total is the unit price times the quantity.
- I can mark paid a order. The stage becomes paid. Call it pay.
- I can send a order. The stage becomes posted. Call it post.
- In a post the stage must be paid.
- I keep a list of orders.
- I can add a order to the list.
- I can change a order in the list.
- The list is kept.
- The newest order comes first.
- A order remembers the day and the time it was added.
- A order belongs to a customer.
- In a new order the standing of the customer must be active.
- The screen shows how many orders a customer has.
- The screen shows the total of the line total of the orders a customer has.
- A order is due 3 days after it was added.
- A order is marked on the screen when it is overdue.
- The screen shows the day a order is due.
- When a order is overdue I tell the outside dispatch nudge.
- When I add a order I tell the outside order ping.
- The title of the screen is Orders.
- The screen shows the list of orders.
- After I add a order the screen says Oooh a new order just rolled in.

## Limits of the Language and Questions for the Customer

The customer asked for several features that cannot be expressed in the language and should be confirmed with them before expanding the app: multi-item baskets per order, customer logins and owner-only permissions, card or Apple Pay checkout, product photos, Christmas discount codes, VAT applicability, and locking order edits only after posting.

- I cannot say: an order holds multiple different items with separate quantities and frozen historical prices.
- I cannot say: buyers cannot order more than the current stock of an item.
- I cannot say: customers log in and only see their own orders while only the owner can change prices and manage items.
- I cannot say: buyers pay by card or Apple Pay.
- I cannot say: items have photos.
- I cannot say: buyers can use a Christmas discount code.
- I cannot say: buyers can change an order before it is posted and cannot change it after posting.
- I cannot say: whether the business needs VAT registration.

