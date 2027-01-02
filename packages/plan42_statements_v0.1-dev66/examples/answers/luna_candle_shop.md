# Wickandwash

Wickandwash is a small phone-friendly shop for handmade candles, soaps and gift sets. It keeps products, customers and orders together so stock, prices and order progress are clear.

The customer asked for products with names, descriptions, prices and stock counts. I chose sensible limits for a small kitchen business. Products begin as hidden and can be made visible when ready. Stopping a product hides it but keeps its history.

## Products

- Make me a class product in the package wickandwash.
- A product has a name, a description, a price, a stock, a kind and a state.
- The name is text from 1 to 100 letters.
- The description is text from 0 to 1000 letters.
- The price is a number from 0 to 9999 with 2 decimal places.
- The stock is a number from 0 to 99999 with 0 decimal places.
- The kind is one of candle, soap and gift set.
- The state is one of hidden, available and stopped.
- A new product starts with a stock of 0.
- A new product starts with a state of hidden.
- I can add stock to a product. The stock goes up by the amount. Call it make batch.
- The amount is a number from 1 to 99999 with 0 decimal places.
- I can make a product available. The state becomes available. Call it publish.
- I can hide a product. The state becomes hidden. Call it hide.
- I can stop a product. The state becomes stopped. Call it stop.
- In a publish the state must not be stopped.
- The stock must not go under 0.
- A product is marked on the screen when the stock is under 5.
- I keep a list of products.
- I can add a product to the list.
- I can change a product in the list.
- I can close a product in the list.
- The list is kept.
- The newest product comes first.
- A product remembers the day and the time it was added.
- The title of the screen is Wickandwash Products.
- The screen shows the list of products.
- Call the name Name on the screen.
- Call the description Description on the screen.
- Call the price Price on the screen.
- Call the stock Stock left on the screen.
- Call the kind Type on the screen.
- I can find a product by the name.
- The screen shows only the products where the state is available.
- I can show the products where the state is hidden.
- I can show the products where the state is stopped.
- The screen shows only the products where the kind is candle.
- I can show the products where the kind is soap.
- I can show the products where the kind is gift set.
- After I add a product the screen says Your new Wickandwash product is ready to prepare.
- When I add a product I tell the outside stock alert.
- I cannot say: show pictures of products.

The customer asked for a warning when stock falls below 5, so that is marked on the product screen. The language cannot describe a separate alarm message for stock, so the marked product is the supported warning.

## Customers

The customer asked for customer names, email addresses and delivery addresses. I chose limits suitable for ordinary customer records.

- Make me a class customer in the package wickandwash.
- A customer has a name, an email and an address.
- The name is text from 1 to 100 letters.
- The email is text from 3 to 200 letters.
- The address is text from 1 to 500 letters.
- I keep a list of customers.
- I can add a customer to the list.
- I can change a customer in the list.
- The list is kept.
- The newest customer comes first.
- A customer remembers the day and the time it was added.
- The title of the screen is Wickandwash Customers.
- The screen shows the list of customers.
- Call the name Customer name on the screen.
- Call the email Email on the screen.
- Call the address Delivery address on the screen.
- I can find a customer by the name.
- I can find a customer by the email.
- I cannot say: customers can log in and see only their own orders.
- I cannot say: only the shop owner can change products and prices.

Customer accounts and staff permissions are important requirements, but the language cannot describe login or permissions. They should be added by the program builder as a security feature.

## Orders

The customer asked for orders containing several products with different quantities. The language can represent an order and its total, but it cannot represent order lines with both a product and a separate quantity while also preserving the product price at the time of ordering.

- Make me a class order in the package wickandwash.
- A order has a customer name, a total, a state and a note.
- The customer name is text from 1 to 100 letters.
- The total is a number from 0 to 999999 with 2 decimal places.
- The state is one of unpaid, paid, posted and cancelled.
- The note is text from 0 to 1000 letters.
- A new order starts with a state of unpaid.
- I can mark an order paid. The state becomes paid. Call it pay.
- I can post an order. The state becomes posted. Call it post.
- I can cancel an order. The state becomes cancelled. Call it cancel.
- In a post the state must be paid.
- In a pay the state must not be posted.
- In a pay the state must not be cancelled.
- In a cancel the state must not be posted.
- I keep a list of orders.
- I can add an order to the list.
- I can change an order in the list.
- I can close an order in the list.
- The list is kept.
- The newest order comes first.
- An order remembers the day and the time it was added.
- The title of the screen is Wickandwash Orders.
- The screen shows the list of orders.
- Call the customer name Customer on the screen.
- Call the total Order total on the screen.
- Call the state Status on the screen.
- I can find an order by the customer name.
- An order is marked on the screen when the state is unpaid.
- After I add an order the screen says Thank you for your Wickandwash order.
- When I add an order I tell the outside order alert.
- I cannot say: an order contains several different products with a quantity for each product.
- I cannot say: an order stores the product prices that applied when it was placed.
- I cannot say: the order total is calculated from its product quantities and prices.
- I cannot say: an order cannot be changed after it is posted.
- I cannot say: card payments and Apple Pay are accepted.
- I cannot say: a customer can be blocked from ordering.
- I cannot say: an order is marked when it has been unpaid for 3 days.
- I cannot say: I tell the outside reminder when an order has been unpaid for 3 days.
- I cannot say: the shop owner can use a discount code for Christmas.

The customer’s most important safety rule is included: an order cannot be posted unless it is paid. The missing order-line, stock-reservation, payment, blocking, reminder and discount features need a richer language or additional implementation decisions.

## Tax

The customer mentioned uncertainty about VAT. No tax rule is built because the customer did not state whether Wickandwash is VAT registered, what rate applies, or whether prices include VAT. The customer should confirm the applicable tax position with an accountant before prices and receipts are designed.