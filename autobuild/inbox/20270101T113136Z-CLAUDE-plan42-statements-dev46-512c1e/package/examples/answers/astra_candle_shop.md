Worked for 12s

# wickandwash

Wickandwash is a little shop for handmade candles, soaps and gift sets. The owner sells through Instagram and at the Saturday market, so both kinds of sale need to draw from the same stock.

I have chosen four kinds of thing. Products describe what is for sale. Customers describe who buys it. Orders describe individual purchases. Order lines describe the different products and quantities within each purchase.

## Products

The owner wants to prepare products before offering them for sale. I have chosen three states. A draft is being prepared, a live product is for sale and a hidden product has been taken off sale temporarily. Closing a product means retiring it permanently while keeping its history.

I have allowed 100 letters for a name and 2000 for an optional description. Prices have two decimal places. Stock is counted in whole items. A set means a gift set.

- Make me a class product in the package wickandwash.
- A product has a name, a description, a price, a stock, a kind and a state.
- The name is text from 1 to 100 letters.
- The description is text from 0 to 2000 letters.
- The price is a number from 0 to 9999 with 2 decimal places.
- The stock is a number from 0 to 99999 with 0 decimal places.
- The kind is one of candle, soap and set.
- The state is one of draft, live and hidden.
- A new product starts with a stock of 0.
- A new product starts with a state of draft.

### Making and selling products

The owner should be able to enter the size of a new batch without working out the resulting stock. Selling works in the opposite direction. The lower limit of zero prevents the last lavender candle being sold twice.

- The amount is a number from 1 to 99999 with 0 decimal places.
- I can add a batch to a product. The stock goes up by the amount. Call it restock.
- I can sell a product. The stock goes down by the amount. Call it sell.
- In a sell the state must be live.
- The stock must not go under 0.
- The stock must not go over 99999.
- I can publish a product. The state becomes live. Call it publish.
- In a publish the state must not be live.
- I can hide a product. The state becomes hidden. Call it hide.
- In a hide the state must be live.

### The product list

The shop opens with products that are on sale. The owner also needs access to unfinished and temporarily hidden products. The requested warning applies when fewer than five items remain, including when none remain.

- I keep a list of products.
- I can add a product to the list.
- I can change a product in the list.
- I can close a product in the list.
- The screen does not show a closed product.
- The list is kept.
- The list is in the order of the name.
- A product remembers the day and the time it was added.
- The title of the screen is wickandwash.
- The screen shows the list of products.
- Call the name Product name on the screen.
- Call the description About this product on the screen.
- Call the price Price on the screen.
- Call the stock Stock left on the screen.
- Call the kind Product type on the screen.
- Call the state Availability on the screen.
- I can find a product by the name.
- A product is marked on the screen when the stock is under 5.
- The screen shows only the products where the state is live.
- I can show the products where the state is draft.
- I can show the products where the state is hidden.
- I can show the products where the kind is candle.
- I can show the products where the kind is soap.
- I can show the products where the kind is set.
- After I add a product the screen says A little something new is in the making.
- After I change a product the screen says Product details updated.
- After I close a product the screen says Retired from the shop and kept in the records.
- I cannot say: each product can have photographs that the owner can upload and customers can view.
- I cannot say: customers can filter products by kind while seeing only live products.
- I cannot say: a closed product cannot be sold through any route.

## Customers

The owner has many returning customers. Keeping their details separately means their purchases can be associated with the same person over time.

I have allowed 100 letters for a name, 254 for an email address and 500 for a delivery address. New customers are active. Blocking is reversible because the owner may settle a disagreement with a customer.

- Make me a class customer in the package wickandwash.
- A customer has a name, an email, an address and a state.
- The name is text from 1 to 100 letters.
- The email is text from 3 to 254 letters.
- The address is text from 1 to 500 letters.
- The state is one of active and blocked.
- A new customer starts with a state of active.
- I can block a customer. The state becomes blocked. Call it block.
- In a block the state must be active.
- I can unblock a customer. The state becomes active. Call it unblock.
- In an unblock the state must be blocked.
- I keep a list of customers.
- I can add a customer to the list.
- I can change a customer in the list.
- The list is kept.
- The list is in the order of the name.
- A customer remembers the day and the time it was added.
- The title of the screen is wickandwash customers.
- The screen shows the list of customers.
- Call the name Customer name on the screen.
- Call the email Email address on the screen.
- Call the address Delivery address on the screen.
- Call the state Ordering status on the screen.
- I can find a customer by the name.
- I can find a customer by the email.
- A customer is marked on the screen when the state is blocked.
- I can show the customers where the state is active.
- I can show the customers where the state is blocked.
- After I add a customer the screen says Welcome to wickandwash.
- I cannot say: an email address must be a valid email address.
- I cannot say: two customer accounts cannot use the same email address.

## Orders

An order belongs to one customer. I have chosen four states to distinguish an order awaiting payment, a paid order awaiting dispatch, a posted order and a cancelled order.

I have also included the source of the sale so the owner can distinguish Instagram orders, market sales and purchases made through the shop. An optional note allows for special instructions.

Adding an order represents the moment the customer places it. This is when the three-day clock starts and the owner receives a notification.

- Make me a class order in the package wickandwash.
- An order has a state, a source and a note.
- The state is one of unpaid, paid, posted and cancelled.
- The source is one of shop, instagram and market.
- The note is text from 0 to 1000 letters.
- A new order starts with a state of unpaid.
- A new order starts with a source of shop.

### Payment, posting and cancellation

The owner has twice posted unpaid orders. Posting therefore requires the paid state. Payment can only be recorded against an unpaid order.

The customer can cancel an unpaid or paid order. Posting and cancellation are final decisions. I have left general order editing out so that changing an order cannot bypass these rules.

- I can record payment for an order. The state becomes paid. Call it pay.
- In a pay the state must be unpaid.
- I can post an order. The state becomes posted. Call it post.
- In a post the state must be paid.
- I can cancel an order. The state becomes cancelled. Call it cancel.
- In a cancel the state must not be posted.
- In a cancel the state must not be cancelled.

### The order list and reminders

The owner wants the latest orders first and a nudge after three days. I have chosen separate notifications for new orders and overdue orders so the owner can distinguish them.

- I keep a list of orders.
- I can add an order to the list.
- The list is kept.
- The newest order comes first.
- An order remembers the day and the time it was added.
- An order belongs to a customer.
- In a new order the state of the customer must be active.
- The screen shows how many orders a customer has.
- An order is due 3 days after it was added.
- An order is marked on the screen when it is overdue.
- The screen shows the day an order is due.
- When an order is overdue I tell the outside order reminder.
- When I add an order I tell the outside new order alert.
- The title of the screen is wickandwash orders.
- The screen shows the list of orders.
- Call the state Order status on the screen.
- Call the source Where the order came from on the screen.
- Call the note Special instructions on the screen.
- I can show the orders where the state is unpaid.
- I can show the orders where the state is paid.
- I can show the orders where the state is posted.
- I can show the orders where the state is cancelled.
- After I add an order the screen says Your order is in and someone in a little kitchen is doing a happy dance.
- I cannot say: posted and cancelled orders automatically stop being overdue and stop producing reminders.
- I cannot say: an order keeps a copy of the delivery address that applied when it was placed.
- I cannot say: cancelling a paid order starts a refund.

## Order lines

A customer may buy two lavender candles, three soaps and a gift set in one order. Each different product gets its own order line. Each line belongs to both the order and the product.

The price charged belongs to the order line. This preserves the original charge when the owner changes the current product price. I have chosen whole quantities from 1 to 9999 and the same money limits as the product price.

The line total is the quantity multiplied by the price charged. Adding the line totals gives the amount due for the order.

- Make me a class order line in the package wickandwash.
- An order line has a quantity and a charged price.
- The quantity is a number from 1 to 9999 with 0 decimal places.
- The charged price is a number from 0 to 9999 with 2 decimal places.
- The line total is the quantity times the charged price.
- I keep a list of order lines.
- I can add an order line to the list.
- The list is kept.
- The oldest order line comes first.
- An order line belongs to an order.
- An order line belongs to a product.
- In a new order line the state of the order must be unpaid.
- In a new order line the state of the product must be live.
- When I add an order line I sell the product with the quantity.
- The screen shows how many order lines an order has.
- The screen shows the total of the line total of the order lines an order has.
- The screen shows how many order lines a product has.
- The title of the screen is wickandwash order items.
- The screen shows the list of order lines.
- Call the quantity Quantity on the screen.
- Call the charged price Price per item on the screen.
- Call the line total Item total on the screen.

### Keeping stock and prices correct

Adding an order line uses the product's sale action. If the requested quantity would take stock below zero, the sale is refused and the line is not added.

The charged price is a separate value, so later product price changes leave existing order lines alone. The language cannot automatically obtain that value from the product. This needs particular attention before customers can place orders themselves.

- I cannot say: automatically copy the current product price into the charged price when an order line is added.
- I cannot say: customers cannot choose or alter the charged price.
- I cannot say: customers can collect products and quantities in a basket before placing an order.
- I cannot say: placing an order adds all its lines and deducts all its stock together or refuses the whole purchase if any product has insufficient stock.
- I cannot say: an order must contain at least one order line before it can be paid or posted.
- I cannot say: cancelling an order automatically returns every ordered quantity to the corresponding product exactly once.
- I cannot say: customers can amend quantities or remove items before posting with the corresponding stock and payment adjustments.
- I cannot say: the owner can see the customers who bought a particular product through its order lines and orders.

## Access and payments

Customer privacy and control of prices are essential. Customers need personal accounts, while the owner needs authority over the shop and its records.

Recording that an order has been paid is supported. Collecting money and confirming that a payment succeeded require additional facilities.

- I cannot say: customers can create accounts and log in securely.
- I cannot say: customers can only see their own orders and personal details.
- I cannot say: only the owner can change product details, prices, stock and availability.
- I cannot say: only the owner can block customers, record manual payments and mark orders as posted.
- I cannot say: a blocked customer cannot bypass the ordering restriction by creating another account.
- I cannot say: customers can pay by card or Apple Pay.
- I cannot say: an order is automatically marked paid only after the payment provider confirms successful payment.
- I cannot say: a failed payment leaves the order unpaid.
- I cannot say: the owner can record cash payments received at the Saturday market.
- I cannot say: the shop adapts to a phone with readable product descriptions, clear photographs and controls suitable for touch.

## Christmas discounts

The owner mentioned a Christmas discount as a possibility. Before introducing it, the owner should decide the discount amount, the dates for which it is valid, which products qualify and whether a customer may use it more than once.

- I cannot say: the owner can create a Christmas discount code with a start date, an expiry date and a discount amount.
- I cannot say: a valid discount code reduces the order total and preserves the discount originally given.

## VAT and other decisions

The owner is unsure whether VAT applies. The business location, VAT registration position and applicable tax treatment need confirming before tax calculations are introduced. I have made no assumption about a tax rate.

The owner should also be asked which currency to display, whether postage is included in the selling price, how market collections work and how long an unpaid order should reserve stock. The three-day reminder does not itself cancel an order.

- I cannot say: calculate and display VAT according to the confirmed tax position of the business.
- I cannot say: show the agreed currency alongside every monetary amount.
- I cannot say: calculate delivery charges according to the chosen delivery or collection method.
- I cannot say: automatically release reserved stock when an unpaid order reaches an agreed expiry time.