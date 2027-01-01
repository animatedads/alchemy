# Wick and Wash Starter App Specification

The customer runs a small kitchen business selling candles, soap, and gift sets via Instagram DMs and Saturday markets. They want to stop double-selling stock, keep historical pricing, track orders and dispatch, and manage a repeat group of roughly 30 customers.

## Products

The customer asked for items with a name, description, price, stock count, and type (`candle`, `soap`, or `gift_set`), plus the ability to stage items before listing, hide discontinued items without losing history, restock in batches, search by name, filter by type, and get a low-stock warning under 5. I chose the package `wickandwash` and the class `product`, with a 0-to-500 batch restock limit, a 0-to-9999 stock ceiling, and a 0-to-999 price range.

- Make me a class product in the package wickandwash.
- A product has a name, a blurb, a price, a stock and a kind.
- The name is text from 1 to 80 letters.
- The blurb is text from 0 to 400 letters.
- The price is a number from 0 to 999 with 2 decimal places.
- The stock is a number from 0 to 9999 with 0 decimal places.
- The kind is one of candle, soap and giftset.
- A new product starts with a stock of 0.
- A new product starts with a kind of candle.
- The batch is a number from 1 to 500 with 0 decimal places.
- I can make a batch of a product. The stock goes up by the batch. Call it restock.
- I can sell a unit of a product. The stock goes down by 1. Call it sell.
- The stock must not go under 0.
- I keep a list of products.
- I can add a product to the list.
- I can change a product in the list.
- I can close a product in the list.
- The list is kept.
- The list is in the order of the name.
- A product remembers the day and the time it was added.
- The title of the screen is Wick and Wash Products.
- The screen shows the list of products.
- Call the price Price in pounds on the screen.
- Call the stock Left in stock on the screen.
- After I add a product the screen says Freshly poured and ready to list.
- I can find a product by the name.
- A product is marked on the screen when the stock is under 5.
- I can show the products where the kind is candle.
- I can show the products where the kind is soap.
- The screen shows the total of the stock of the products.

## Customers

The customer described buyers with a name, email, and delivery address, noting that repeat buyers are common and one non-paying buyer must be blocked from ordering. I chose a `status` field (`active` or `blocked`) and an `order` class belonging to a `customer` so order history, totals, payment gating, dispatch tracking, and 3-day nudges can be expressed in the language.

- Make me a class customer in the package wickandwash.
- A customer has a full name, an email, an address and a status.
- The full name is text from 1 to 80 letters.
- The email is text from 3 to 120 letters.
- The address is text from 1 to 240 letters.
- The status is one of active and blocked.
- A new customer starts with a status of active.
- I can block a customer. The status becomes blocked. Call it block.
- I can unblock a customer. The status becomes active. Call it unblock.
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

The customer wants orders that show newest first with timestamps, track totals and historical prices, prevent posting unpaid orders, lock changes after posting, nudge after 3 days, notify on arrival, and show a friendly confirmation message. I kept `order` as a separate class belonging to `customer` because the language only supports one `belongs to` relation per class, so multi-item line baskets cannot be represented directly.

- Make me a class order in the package wickandwash.
- A order has a unit price, a quantity and a stage.
- The unit price is a number from 0 to 999 with 2 decimal places.
- The quantity is a number from 1 to 500 with 0 decimal places.
- The stage is one of placed, paid and posted.
- A new order starts with a stage of placed.
- The line total is the unit price times the quantity.
- I can mark paid a order. The stage becomes paid. Call it pay.
- I can dispatch a order. The stage becomes posted. Call it post.
- In a post the stage must be paid.
- I keep a list of orders.
- I can add a order to the list.
- I can change a order in the list.
- The list is kept.
- The newest order comes first.
- A order remembers the day and the time it was added.
- A order belongs to a customer.
- In a new order the status of the customer must be active.
- The screen shows how many orders a customer has.
- The screen shows the total of the line total of the orders a customer has.
- A order is due 3 days after it was added.
- A order is marked on the screen when it is overdue.
- The screen shows the day a order is due.
- When a order is overdue I tell the outside dispatch nudge.
- When I add a order I tell the outside new order ping.
- The title of the screen is Orders.
- The screen shows the list of orders.
- After I add a order the screen says Oooh a new order just rolled in.

## Wishes Outside the Language and Questions for the Customer

Several parts of the customer's request cannot be expressed in this language and should be confirmed with them before or alongside build-out: login and role-based permissions, card/Apple Pay checkout, photo uploads, Christmas discount codes, VAT thresholds, per-item baskets inside an order, and editing/cancelling orders only before posting.

- I cannot say: an order contains multiple different products with separate quantities and frozen historical prices.
- I cannot say: customers log in and only see their own orders while only the owner can edit prices and manage stock.
- I cannot say: buyers pay by card or Apple Pay inside the app.
- I cannot say: products have photos attached.
- I cannot say: buyers can apply a Christmas discount code.
- I cannot say: orders can be edited or cancelled before posting and locked after posting.
- I cannot say: whether VAT registration applies to the business.
