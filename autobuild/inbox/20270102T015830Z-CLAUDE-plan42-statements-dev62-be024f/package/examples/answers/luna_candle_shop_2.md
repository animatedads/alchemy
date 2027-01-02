# Wickandwash

The customer wants a small shop for handmade candles, soaps and gift sets, with orders and stock kept straight. The customer chose the name Wickandwash. I chose sensible names and starting values for the things below; the customer can be asked later about payment providers, VAT, discount codes, delivery details and what counts as “a few” items left.

## Products

The customer asked for products with a name, blurb, price, stock count and type. Products should be prepared before they appear in the shop, and taken off the shop page when the customer stops making them. Old products must remain available for order history. I chose a stock range up to 99999, a price range up to 99999.99, and a 30-day reminder period for orders that have not been sorted.

- Make me a class product in the package wickandwash.
- A product has a name, a blurb, a price, a stock and a type.
- The name is text from 1 to 80 letters.
- The blurb is text from 0 to 500 letters.
- The price is a number from 0.01 to 99999.99 with 2 decimal places.
- The stock is a number from 0 to 99999 with 0 decimal places.
- The type is one of candle, soap and gift set.
- A new product starts with a stock of 0.
- A new product starts with a type of candle.
- I can prepare a product. The type becomes candle. Call it prepare.
- I can put a product in the shop. The type becomes candle. Call it publish.
- I can take a product out of the shop. The type becomes candle. Call it unpublish.
- I can make a batch of a product. The stock goes up by the batch size. Call it restock.
- The batch size is a number from 1 to 99999 with 0 decimal places.
- I can change a product in the list.
- The stock must not go under 0.
- I keep a list of products.
- I can add a product to the list.
- The list is kept.
- The newest product comes first.
- The title of the screen is Wickandwash Shop.
- The screen shows the list of products.
- I can find a product by the name.
- I can show the products where the type is candle.
- I can show the products where the type is soap.
- I can show the products where the type is gift set.
- A product is marked on the screen when the stock is under 5.
- When I add a product I tell the outside shop owner.

The language cannot express separate preparation and publication states while also preserving the candle, soap or gift set type, nor can it express who may change prices or the shop’s phone layout and product pictures.

- I cannot say: a product can be prepared without being visible in the shop, published to the shop while keeping its candle, soap or gift set type, and unpublished while remaining in the list and in past orders.
- I cannot say: only the shop owner can change product details and prices.
- I cannot say: the shop page is designed for phone screens and shows product pictures.

## Customers

The customer wants repeat customers to have accounts with a name, email address and delivery address. A customer who is blocked must not be able to order. Customers should only see their own orders.

- Make me a class customer in the package wickandwash.
- A customer has a name, an email and a delivery address.
- The name is text from 1 to 80 letters.
- The email is text from 1 to 120 letters.
- The delivery address is text from 1 to 300 letters.
- A new customer starts with a standing of trusted.
- The standing is one of trusted and barred.
- I can block a customer. The standing becomes barred. Call it block.
- I can unblock a customer. The standing becomes trusted. Call it unblock.
- I keep a list of customers.
- I can add a customer to the list.
- I can change a customer in the list.
- The list is kept.
- The list is in the order of the name.
- The title of the screen is Customers.
- The screen shows the list of customers.

The language cannot express customer login or restrict each customer’s view to their own orders.

- I cannot say: customers log in and can see only their own orders.

## Orders

The customer wants orders containing several products in different quantities. The order total must be calculated using the prices at the time of ordering, and old orders must keep those prices after product prices change. Orders can be changed until posted, must be paid before posting, and should trigger a nudge after three days if still unsorted. I chose an order status that begins as ordered.

- Make me a class order in the package wickandwash.
- An order has a total, a status and a customer name.
- The total is a number from 0 to 99999999.99 with 2 decimal places.
- The status is one of ordered, paid and posted.
- The customer name is text from 1 to 80 letters.
- A new order starts with a status of ordered.
- I can mark an order as paid. The status becomes paid. Call it pay.
- I can post an order. The status becomes posted. Call it post.
- In a post the status must be paid.
- I can change an order in the list.
- I keep a list of orders.
- I can add an order to the list.
- The list is kept.
- The newest order comes first.
- An order remembers the day and the time it was added.
- The title of the screen is Orders.
- The screen shows the list of orders.
- When I add an order I tell the outside shop owner.
- An order is due 3 days after it was added.
- An order is marked on the screen when it is overdue.
- The screen shows the day an order is due.
- When an order is overdue I tell the outside shop owner.

The language cannot represent multiple product lines with quantities, record each product’s price at order time, reduce stock when an order is placed, or prevent stock from going below zero when ordering. It also cannot express that an order becomes unchangeable after posting.

- I cannot say: an order contains several products, each with a quantity and the product price at the time of ordering, and its total is the sum of each quantity multiplied by that saved price.
- I cannot say: placing an order reduces each product’s stock by its ordered quantity and is refused if any requested quantity exceeds available stock.
- I cannot say: an order can be changed before it is posted and cannot be changed after it is posted.
- I cannot say: customers with a barred standing cannot place orders.
- I cannot say: after an order is placed the screen says Thank you, your lovely things are on their way.

## Payments and shop options

The customer asked for card and Apple Pay payments and mentioned Christmas discount codes. These features need a payment provider and discount rules that the customer has not specified. VAT treatment also needs to be confirmed by the customer.

- I cannot say: customers can pay by card or Apple Pay through a payment provider.
- I cannot say: the shop supports discount codes, including a Christmas discount code.
- I cannot say: the shop calculates, displays or charges VAT.