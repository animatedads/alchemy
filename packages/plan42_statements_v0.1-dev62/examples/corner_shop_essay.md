# Corner shop

My customer sells soap and candles from a market stall and wants to sell online too.
She is tired of counting stock by hand, so a sale must take the stock down by itself.

## What she sells

Make me a class product in the package shop.
A product has a name, a description, a price, a stock and a state.
The name is text from 1 to 60 letters.
The description is text from 0 to 250 letters.
The price is a number from 0 to 9999 with 2 decimal places.
The stock is a number from 0 to 9999 with 0 decimal places.
The state is one of on sale and hidden.
A new product starts with a state of on sale.
The units is a number from 1 to 99 with 0 decimal places.
I can sell a product. The stock goes down by the units. Call it sell.
In a sell the state must be on sale.
I can restock a product. The stock goes up by the units. Call it restock.
The stock must not go under 0.
I can hide a product. The state becomes hidden. Call it hide.
I keep a list of products.
I can add a product to the list.
I can change a product in the list.
I can find a product by the name.
The list is in the order of the name.
The list is kept.
The title of the screen is Shop.
The screen shows the list of products.
The screen shows only the products where the state is on sale.

## Who buys

Most buyers are regulars, and she knows them by name.

Make me a class customer in the package shop.
A customer has a name, an email and an address.
The name is text from 1 to 60 letters.
The email is text from 5 to 80 letters.
The address is text from 5 to 200 letters.
I keep a list of customers.
I can add a customer to the list.
I can change a customer in the list.
I can find a customer by the name.
The list is in the order of the name.
The list is kept.
The title of the screen is Customers.
The screen shows the list of customers.

## Orders

An order goes through four steps and never skips one.

Make me a class order in the package shop.
An order has a state.
The state is one of basket, placed, paid and sent.
A new order starts with a state of basket.
I can place an order. The state becomes placed. Call it place.
In a place the state must be basket.
I can pay an order. The state becomes paid. Call it pay.
In a pay the state must be placed.
I can send an order. The state becomes sent. Call it send.
In a send the state must be paid.
I keep a list of orders.
I can add an order to the list.
The newest order comes first.
The list is kept.
An order remembers the day and the time it was added.
An order belongs to a customer.
The title of the screen is Orders.
The screen shows the list of orders.

## What is in an order

Make me a class line in the package shop.
A line has a quantity and a paid price.
The quantity is a number from 1 to 99 with 0 decimal places.
The paid price is a number from 0 to 9999 with 2 decimal places.
The line total is the quantity times the paid price.
I keep a list of lines.
I can add a line to the list.
The oldest line comes first.
The list is kept.
A line belongs to an order.
A line belongs to a product.
When I add a line I sell the product with the quantity.
The screen shows the total of the line total of the lines an order has.
The title of the screen is Basket lines.
The screen shows the list of lines.

## Who may do what

A customer logs on with the email and a password.
A customer sees only the orders of the customer.
Only staff can hide a product.
The card is charged when the order is placed.
