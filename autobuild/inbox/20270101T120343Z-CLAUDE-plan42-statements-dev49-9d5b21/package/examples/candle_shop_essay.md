# Wick and Wash

Claude (Opus 5.6), the reference answer to docs/PROMPT_VIBE_CANDLE_SHOP.md.

She sells candles and soap, and loses track of stock and of who has paid. So two
things matter most: stock goes down by itself when something is put in an
order, and nothing is posted before it is paid.

## What she sells

A new product is a draft until she puts it out. I chose 5 as "the last few",
because she said under 5.

- Make me a class product in the package wickandwash.
- A product has a name, a blurb, a sort, a price, a stock and a state.
- The name is text from 1 to 60 letters.
- The blurb is text from 0 to 250 letters.
- The sort is one of candle, soap and gift set.
- The price is a number from 0 to 500 with 2 decimal places.
- The stock is a number from 0 to 999 with 0 decimal places.
- The state is one of draft, on show and taken down.
- A new product starts with a sort of candle.
- A new product starts with a state of draft.
- The units is a number from 1 to 99 with 0 decimal places.
- I can put a product on show. The state becomes on show. Call it show.
- I can take down a product. The state becomes taken down. Call it hide.
- I can make a batch of a product. The stock goes up by the units. Call it batch.
- I can sell a product. The stock goes down by the units. Call it sell.
- In a sell the state must be on show.
- The stock must not go under 0.
- I can say that a product is a soap. The sort becomes soap. Call it soap.
- I can say that a product is a gift set. The sort becomes gift set. Call it gift.
- I keep a list of products.
- I can add a product to the list.
- I can change a product in the list.
- I can close a product in the list.
- The screen does not show a closed product.
- The list is kept.
- The list is in the order of the name.
- I can find a product by the name.
- A product is marked on the screen when the stock is under 5.
- I can show the products where the sort is soap.
- I can show the products where the sort is candle.
- The title of the screen is Wick and Wash.
- The screen shows the list of products.

## Who buys

Somebody who never pays can be blocked, and let back in.

- Make me a class customer in the package wickandwash.
- A customer has a name, an email, an address and a standing.
- The name is text from 1 to 60 letters.
- The email is text from 5 to 80 letters.
- The address is text from 5 to 200 letters.
- The standing is one of good and blocked.
- A new customer starts with a standing of good.
- I can block a customer. The standing becomes blocked. Call it block.
- I can let back a customer. The standing becomes good. Call it allow.
- I keep a list of customers.
- I can add a customer to the list.
- I can change a customer in the list.
- The list is kept.
- The list is in the order of the name.
- I can find a customer by the name.
- The title of the screen is Customers.
- The screen shows the list of customers.

## Orders

Basket, placed, paid, sent. It can be cancelled until it is sent.

- Make me a class order in the package wickandwash.
- An order has a note and a state.
- The note is text from 0 to 100 letters.
- The state is one of basket, placed, paid, sent and cancelled.
- A new order starts with a state of basket.
- I can place an order. The state becomes placed. Call it place.
- In a place the state must be basket.
- I can pay an order. The state becomes paid. Call it pay.
- In a pay the state must be placed.
- I can send an order. The state becomes sent. Call it send.
- In a send the state must be paid.
- I can cancel an order. The state becomes cancelled. Call it cancel.
- In a cancel the state must not be sent.
- I keep a list of orders.
- I can add an order to the list.
- I can close an order in the list.
- The list is kept.
- The newest order comes first.
- An order remembers the day and the time it was added.
- An order belongs to a customer.
- In a new order the standing of the customer must be good.
- An order is due 3 days after it was added.
- An order is marked on the screen when it is overdue.
- An order is not overdue when the state is sent.
- An order is not overdue when the state is cancelled.
- When an order is overdue I tell the outside nudge.
- When I add an order I tell the outside new order.
- After I add an order the screen says Ooh, somebody has good taste.
- The title of the screen is Orders.
- The screen shows the list of orders.

## What is in an order

The price charged is kept in the item, so a later price change leaves it alone.

- An order contains several products, each with a quantity and a price.
- The quantity is a number from 1 to 99 with 0 decimal places.
- The line total is the quantity times the price.
- In a new order product the state of the order must be basket.
- When I add an order product I sell the product with the quantity.
- The screen shows the total of the line total of the order products an order has.

## Who may do what

A customer makes an account with the email address, sees the products that are on show and their own orders, and can order and cancel. Everything else is for the owner. She records the payment herself: while no payment service is connected, a customer who could say "paid" would get a parcel for nothing. I decided that a customer does not change their own address yet: ask whether they should.

- The app needs a log on.
- The accounts are kept in the database.
- A customer logs on with the email.
- A customer can sign up.
- A customer sees only the products where the state is on show.
- A customer sees only the orders of the customer.
- A customer can add, place and cancel an order.
- Only the owner can add, change, show, hide, batch, soap and gift a product.
- Only the owner can block and allow a customer.
- Only the owner can pay and send an order.

## What I could not say

- I cannot say: a cancelled order puts its items back in stock.
- I cannot say: payment by card or Apple Pay.
- I cannot say: a picture of each product.
- I cannot say: a discount code.
- I cannot say: the pages are made for a phone.

Ask her whether she is registered for VAT. I left it out.
