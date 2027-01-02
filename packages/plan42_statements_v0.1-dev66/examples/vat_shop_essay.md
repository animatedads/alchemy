# The till of a small shop

The prices on the shelf have the VAT in them. The owner asks once for an order, and it is charged.

- Make me a class product in the package shop.
- A product has a name, a price and a vat rate.
- The name is text from 1 to 60 letters.
- The price is a number from 0 to 9999 with 2 decimal places.
- The vat rate is a number from 0 to 30 with 1 decimal places.
- I keep a list of products. I can add a product to the list. I can change a product in the list.
- The list is kept.
- The title of the screen is Products.
- The screen shows the list of products.
- Make me a class order in the package shop.
- An order has a customer name and a vat.
- The customer name is text from 1 to 60 letters.
- The vat is a number from 0 to 99999 with 2 decimal places.
- A new order starts with a vat of 0.
- I keep a list of orders. I can add an order to the list.
- The list is kept.
- The title of the screen is Orders.
- The screen shows the list of orders.
- An order contains several products, each with a quantity, a price and a vat rate.
- The quantity is a number from 1 to 99 with 0 decimal places.
- I can remove an order product from the list.
- The app uses the known API vat.invoice.
- I can ask vat.invoice for the VAT of an order. Call it tax.
- The VAT of a tax is for GB at the vat rate, included in the price.
- The vat becomes the VAT of a tax.
- The app needs a log on.
- Only the owner can tax an order.
- Only the owner can add and change a product.
