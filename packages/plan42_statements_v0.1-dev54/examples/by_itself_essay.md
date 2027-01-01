# Wick and Wash

The customer makes candles, soap and gift sets, sells to a small group of repeat customers, and needs stock, customers and orders kept straight so the same last item is not sold twice. I have called the shop wickandwash, as asked. The customer did not give limits, so I chose generous kitchen-scale limits: names up to 60 letters, blurbs up to 300 letters, prices up to 500, and batches up to 999. I chose the words draft, live and hidden for whether a product is being prepared, is for sale, or has been taken down. A product starts as a draft, because she wants to get things ready before putting them out.

## Products

A product has a name, a blurb, a price, a stock, a kind and a state. Price can be changed in the list, which is how she fixes prices. Stock has a starting value, so it is never typed in directly; it changes only when she makes a batch, when an order takes items, or when a cancelled order puts items back. That, with stock never going under nought, is what stops selling more than she has. Products are closed rather than removed, so old products leave the page but their history stays for knowing who bought what. She should be asked whether gift set should be one kind, as I have made it, or whether the contents of a gift set also need tracking; I have not tracked contents.

- Make me a class product in the package wickandwash.
- A product has a name, a blurb, a price, a stock, a kind and a state.
- The name is text from 1 to 60 letters.
- The blurb is text from 0 to 300 letters.
- The price is a number from 0 to 500 with 2 decimal places.
- The stock is a number from 0 to 9999 with 0 decimal places.
- The kind is one of candle, soap and giftset.
- The state is one of draft, live and hidden.
- A new product starts with a stock of 0.
- A new product starts with a state of draft.
- The batch is a number from 1 to 999 with 0 decimal places.
- I can make more of a product. The stock goes up by the batch. Call it restock.
- I can sell a product. The stock goes down by the batch. Call it sell.
- I can put back a product. The stock goes up by the batch. Call it return.
- The stock must not go under 0.
- I can put out a product. The state becomes live. Call it publish.
- I can take down a product. The state becomes hidden. Call it hide.
- I keep a list of products.
- I can add a product to the list.
- I can change a product in the list.
- I can close a product in the list.
- The screen does not show a closed product.
- The list is kept.
- The list is in the order of the name.
- The title of the screen is Wick and Wash products.
- The screen shows the list of products.
- Call the stock How many left on the screen.
- Call the price Price in pounds on the screen.
- I can find a product by the name.
- A product is marked on the screen when the stock is under 5.
- I can show the products where the kind is candle.
- I can show the products where the kind is soap.
- I can show the products where the kind is giftset.
- I can show the products where the state is draft.
- I can show the products where the state is live.
- I can show the products where the state is hidden.

## Customers

A customer has a name, an email, an address and a standing. I chose trusted and blocked for standing, starting at trusted, so the man who never pays can be blocked and then cannot place a new order. Customers log on with their email and can sign up themselves, because she sells through messages and the market to mostly the same thirty people. She should be asked whether new sign-ups should be allowed freely or whether she wants to approve people first; I chose free sign-up as the simpler reading of customers logging in.

- Make me a class customer in the package wickandwash.
- A customer has a name, an email, an address and a standing.
- The name is text from 1 to 60 letters.
- The email is text from 3 to 100 letters.
- The address is text from 1 to 200 letters.
- The standing is one of trusted and blocked.
- A new customer starts with a standing of trusted.
- I can block a customer. The standing becomes blocked. Call it block.
- I can unblock a customer. The standing becomes trusted. Call it unblock.
- In a block the standing must be trusted.
- In an unblock the standing must be blocked.
- I keep a list of customers.
- I can add a customer to the list.
- I can change a customer in the list.
- The list is kept.
- The list is in the order of the name.
- The title of the screen is Customers.
- The screen shows the list of customers.
- Call the address Where to send it on the screen.
- I can find a customer by the name.
- I can find a customer by the email.
- A customer is marked on the screen when the standing is blocked.
- I can show the customers where the standing is blocked.

## Orders

An order belongs to one customer and contains several products in different amounts. The price on each line is copied from the product when the line is added, so later price rises do not change old orders, and the screen shows the total of the line values so she no longer needs her phone calculator. I chose the progress words ordered, paid, posted and cancelled. Posting requires paid, which answers her December mistake. Cancelling is allowed only before posting, and a cancelled order puts its items back into stock. Adding a line takes stock at once and refuses if there is not enough, and only live products can be ordered. Newest orders come first and remember when they arrived. An order is due three days after it was added, as she asked for a nudge then, unless it is posted or cancelled. She should be asked whether paid but unposted orders should still nudge her; I decided yes, because she said she had not sorted it, and posting is the sorting that matters. She should also be asked whether stock should be taken when the order is placed or only when it is paid; I chose when placed, because her main pain is selling the last one twice.

- Make me a class order in the package wickandwash.
- An order has a progress.
- The progress is one of ordered, paid, posted and cancelled.
- A new order starts with a progress of ordered.
- I can take payment for an order. The progress becomes paid. Call it pay.
- In a pay the progress must be ordered.
- I can post an order. The progress becomes posted. Call it post.
- In a post the progress must be paid.
- I can cancel an order. The progress becomes cancelled. Call it cancel.
- In a cancel the progress must not be posted.
- In a cancel the progress must not be cancelled.
- I keep a list of orders.
- I can add an order to the list.
- The list is kept.
- The newest order comes first.
- An order remembers the day and the time it was added.
- An order belongs to a customer.
- In a new order the standing of the customer must be trusted.
- When I add an order I tell the outside owner.
- After I add an order the screen says Thank you lovely your order is in and the kettle is on.
- An order contains several products, each with a quantity and a price.
- The quantity is a number from 1 to 99 with 0 decimal places.
- The value is the quantity times the price.
- In a new order product the state of the product must be live.
- When I add an order product I sell the product with the quantity.
- When I cancel an order I return the product of each order product with the quantity.
- Nobody can sell a product by hand.
- Nobody can return a product by hand.
- The order products have no page of their own.
- The screen shows the total of the value of the order products an order has.
- The screen shows how many orders a customer has.
- An order is due 3 days after it was added.
- An order is marked on the screen when it is overdue.
- The screen shows the day an order is due.
- An order is not overdue when the progress is posted.
- An order is not overdue when the progress is cancelled.
- When an order is overdue I tell the outside owner.
- The title of the screen is Orders.
- The screen shows the list of orders.
- I can show the orders where the progress is ordered.
- I can show the orders where the progress is paid.
- I can show the orders where the progress is posted.
- I can show the orders where the progress is cancelled.

## Who may do what

Customers log in and see only their own orders, and only live products, so drafts and taken-down things stay private. Only the owner manages products and customers and marks orders paid and posted, because only she can change prices and stuff. Customers can place orders and cancel their own orders before posting. I used the role name owner for her. She should be asked who else, if anyone, should ever have the owner role.

- The app needs a log on.
- The accounts are kept in the database.
- A customer logs on with the email.
- A customer can sign up.
- Only the owner can manage a product.
- Only the owner can manage a customer.
- Only the owner can pay and post an order.
- A customer sees only the orders of the customer.
- A customer sees only the products where the state is live.
- A customer can see a product.
- A customer can add an order.
- A customer can cancel an order.

## What I cannot say

These are wishes from her message that the language has no sentence for. Card payments and pictures matter most and she should be asked about them first, then discount codes. On VAT, she thinks she does not need it, so I left it out of the app and listed it here only so she can check with someone who knows.

- I cannot say: customers pay by card or Apple Pay.
- I cannot say: each product has pictures of the candles and soap.
- I cannot say: the shop looks nice on a phone.
- I cannot say: a discount code for Christmas reduces the total.
- I cannot say: VAT is added or shown.
- I cannot say: orders from Instagram messages and the Saturday market come in by themselves.