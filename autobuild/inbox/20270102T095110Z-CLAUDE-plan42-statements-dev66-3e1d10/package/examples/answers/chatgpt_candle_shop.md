```markdown
# wickandwash

## What this app is for

wickandwash is a small shop for a kitchen business making candles, soaps and gift sets. The owner currently sells through Instagram and a Saturday market. Orders arrive in messages, stock is difficult to track, and the same item can accidentally be sold twice.

The app should bring products, stock, customers and orders together. It should help the owner know what is available, who ordered what, how much they owe, whether they have paid, and what still needs posting.

The customer also wants a public shop, customer accounts, photographs, online payments and a pleasant mobile experience. Some of those wishes cannot be expressed in the available language. They are identified separately rather than silently omitted.

The first version will concentrate on reliable records and clear business rules.

I have chosen sensible limits and starting values. Prices are in pounds, quantities are whole numbers, and a new product begins with no stock. The owner can add stock after making a batch.

The business name is wickandwash, and the package name will be wickandwash.

## 1. Products

A product is something the owner makes and sells.

Every product has a name, description, price, stock quantity, type and state.

The three product types are candle, soap and gift set.

A product can be in preparation, available or retired. Preparation means it is not ready to sell. Available means it can be sold. Retired means the owner has stopped offering it.

I chose to keep retired products rather than delete them because the customer explicitly wants old sales to remain understandable.

A product starts in preparation with zero stock.

Product names can contain up to 80 letters, descriptions up to 500 letters, and prices can range from £0 to £1000.

Stock can range from 0 to 100000 units. These limits should comfortably cover a small handmade business.

- Make me a class product in the package wickandwash.
- A product has a name, a description, a price, a stock, a type and a state.
- The name is text from 1 to 80 letters.
- The description is text from 0 to 500 letters.
- The price is a number from 0 to 1000 with 2 decimal places.
- The stock is a number from 0 to 100000 with 0 decimal places.
- The type is one of candle, soap and gift set.
- The state is one of preparation, available and retired.
- A new product starts with a stock of 0.
- A new product starts with a state of preparation.

### Making more stock

When the owner makes another batch, they should enter how many units they made.

The app adds that number to the existing stock rather than replacing it.

I chose a maximum of 10000 units per batch, which is generous for a kitchen business.

Stock must never become negative or exceed its maximum.

- The quantity is a number from 1 to 10000 with 0 decimal places.
- I can make more of a product. The stock goes up by the quantity. Call it restock.
- The stock must not go under 0.
- The stock must not go over 100000.

### Publishing and retiring products

The owner wants to prepare products privately before making them available.

Publishing changes a product from preparation to available.

Taking a product down changes it to retired. Retired products remain in the records.

A retired product can be prepared again if the owner decides to bring it back.

I have chosen to require this preparation step rather than allowing a retired product to become available immediately.

- I can publish a product. The state becomes available. Call it publish.
- In a publish the state must be preparation.
- I can retire a product. The state becomes retired. Call it retire.
- In a retire the state must be available.
- I can prepare a product. The state becomes preparation. Call it prepare.
- In a prepare the state must be retired.

The owner also wants products to disappear from the public shop without disappearing from business history.

The available language can filter products by state, but it cannot create separate public and private product permissions.

- I cannot say: only the shop owner can create products, edit prices, change stock, publish products or retire products.
- I cannot say: customers can only buy available products, while the owner can still inspect products in preparation or retirement.
- I cannot say: a product can be published only when its price is greater than zero and it has stock available.
- I cannot say: products automatically become unavailable for purchase when their stock reaches zero, without changing their saved publication state.

### Product list

The owner needs to search for products by name, find low-stock items quickly and filter the catalogue.

The customer specifically requested a warning when stock falls below five.

I have chosen alphabetical ordering because it makes a small catalogue easy to browse.

The initial list will show available products. Links will allow the owner to inspect products in preparation and retirement.

- I keep a list of products.
- I can add a product to the list.
- I can change a product in the list.
- The list is kept.
- The list is in the order of the name.
- A product remembers the day and the time it was added.
- The title of the screen is wickandwash Products.
- The screen shows the list of products.
- Call the name Product name on the screen.
- Call the description Description on the screen.
- Call the price Price in pounds on the screen.
- Call the stock In stock on the screen.
- Call the type Product type on the screen.
- Call the state Availability on the screen.
- After I add a product the screen says A little handmade magic has been added!
- After I change a product the screen says Your product has been updated.
- I can find a product by the name.
- A product is marked on the screen when the stock is under 5.
- The screen shows only the products where the state is available.
- I can show the products where the state is preparation.
- I can show the products where the state is retired.
- The screen shows the total of the stock of the products.

The customer also requested separate views for candles and soaps.

The available language only supports the specified state-based list filters, not arbitrary filters by product type.

- I cannot say: let people filter the product catalogue to show only candles, only soaps or only gift sets.
- I cannot say: display a prominent low-stock warning saying Only a few left! beside products with fewer than five units.
- I cannot say: attach, upload, store and display photographs of each product.
- I cannot say: show a product photograph beside its name, description, price and availability in a public shop.

## 2. Customers

Customers are people who buy handmade products from wickandwash.

The owner says that many customers order repeatedly, so customer details should be saved for reuse.

Each customer has a name, email address, delivery address and account state.

I have chosen a maximum of 100 letters for names, 254 for email addresses and 500 for delivery addresses.

Customers can be active or blocked.

A customer starts active. Blocking is important because the owner has experienced repeated unpaid orders.

- Make me a class customer in the package wickandwash.
- A customer has a name, an email, an address and a state.
- The name is text from 1 to 100 letters.
- The email is text from 1 to 254 letters.
- The address is text from 1 to 500 letters.
- The state is one of active and blocked.
- A new customer starts with a state of active.

### Blocking customers

The owner must be able to block a customer who repeatedly fails to pay.

Blocking should not erase their previous orders.

An active customer can be blocked, and a blocked customer can later be reinstated.

- I can block a customer. The state becomes blocked. Call it block.
- In a block the state must be active.
- I can unblock a customer. The state becomes active. Call it unblock.
- In an unblock the state must be blocked.

### Customer records

Customer records should be retained because the business has repeat buyers.

The list will be alphabetical, with search by customer name.

I have not included customer deletion because past orders must remain traceable.

- I keep a list of customers.
- I can add a customer to the list.
- I can change a customer in the list.
- The list is kept.
- The list is in the order of the name.
- A customer remembers the day and the time it was added.
- The title of the screen is wickandwash Customers.
- The screen shows the list of customers.
- Call the name Customer name on the screen.
- Call the email Email address on the screen.
- Call the address Delivery address on the screen.
- Call the state Account status on the screen.
- After I add a customer the screen says Customer saved and ready for lovely things!
- After I change a customer the screen says Customer details updated.
- I can find a customer by the name.
- The screen shows only the customers where the state is active.
- I can show the customers where the state is blocked.

### Customer accounts and privacy

The customer wants buyers to log in and see only their own orders.

That requires authentication, access control and customer-specific views, which the available language does not describe.

These requirements are essential before using the app as a real public shop.

- I cannot say: customers can register for an account, log in securely, log out and reset forgotten passwords.
- I cannot say: each logged-in customer can see only their own personal information and orders.
- I cannot say: the shop owner has an administrator account with permission to manage every product, customer and order.
- I cannot say: ordinary customers cannot edit prices, stock, customer blocking status or another customer's information.
- I cannot say: validate email addresses and prevent duplicate customer accounts using the same email.
- I cannot say: protect stored personal information and restrict access to delivery addresses.

## 3. Orders

An order represents a customer's purchase.

An order belongs to one customer and can contain several different products.

The customer wants orders to progress through ordering, payment and posting.

I have chosen five order states:

Draft means the order is being assembled.

Ordered means the customer has submitted it.

Paid means payment has been confirmed.

Posted means the parcel has been dispatched.

Cancelled means the order will not be fulfilled.

A new order starts as a draft.

I have also chosen a separate amount paid field, starting at zero, so the owner can record money received.

The app will use a payment amount from £0 to £100000.

- Make me a class order in the package wickandwash.
- An order has a state and an amount paid.
- The state is one of draft, ordered, paid, posted and cancelled.
- The amount paid is a number from 0 to 100000 with 2 decimal places.
- A new order starts with a state of draft.
- A new order starts with an amount paid of 0.

### Order progress

Submitting an order changes it from draft to ordered.

Payment changes it from ordered to paid.

Posting changes it from paid to posted.

The customer specifically said that unpaid orders must never be posted. This is a firm business rule.

Cancellation is allowed before posting but not after posting.

I have chosen not to allow a cancelled order to be reopened automatically.

- I can submit an order. The state becomes ordered. Call it submit.
- In a submit the state must be draft.
- I can mark paid an order. The state becomes paid. Call it pay.
- In a pay the state must be ordered.
- I can post an order. The state becomes posted. Call it post.
- In a post the state must be paid.
- I can cancel an order. The state becomes cancelled. Call it cancel.
- In a cancel the state must not be posted.
- In a cancel the state must not be cancelled.

The language supports these state changes but cannot express every rule needed for real payments and cancellations.

- I cannot say: an order can be marked paid only after its full total has been received and verified.
- I cannot say: automatically set the amount paid to the order total after successful payment.
- I cannot say: prevent a draft order from being submitted when it contains no products.
- I cannot say: prevent customers from editing an order after it has been posted or cancelled.
- I cannot say: prevent a blocked customer from submitting a new order.
- I cannot say: prevent a cancelled order from being posted, paid or submitted again.
- I cannot say: require the customer to confirm their delivery address before submitting an order.

### Order records

The owner wants the newest orders first, together with the date and time each arrived.

Orders should be retained permanently for business history.

The list will show all orders so the owner can see outstanding and completed work.

The owner should also be able to find orders by their state.

- I keep a list of orders.
- I can add an order to the list.
- I can change an order in the list.
- The list is kept.
- The newest order comes first.
- An order remembers the day and the time it was added.
- The title of the screen is wickandwash Orders.
- The screen shows the list of orders.
- Call the state Order status on the screen.
- Call the amount paid Amount received in pounds on the screen.
- After I add an order the screen says Hooray! A little parcel of happiness is on its way!
- After I change an order the screen says Order updated successfully.
- The screen shows only the orders where the state is ordered.
- I can show the orders where the state is draft.
- I can show the orders where the state is paid.
- I can show the orders where the state is posted.
- I can show the orders where the state is cancelled.

The customer wants an automatic notification when an order arrives.

I have chosen the order submission event, rather than the creation of an unfinished draft, as the meaningful point for notification.

The available language supports an outside notification when a record is added, but not when an existing order changes to submitted.

- When I add an order I tell the outside shop owner.
- I cannot say: notify the owner when a draft order is submitted, rather than when the draft is first created.
- I cannot say: send a push notification or email containing the customer's name, order number, order total and ordered products.
- I cannot say: give each order a unique human-readable order number.

### Orders belonging to customers

Every order must belong to a customer.

A new order must be associated with an active customer.

This rule expresses the owner's wish to stop blocked customers ordering, although it does not cover a customer becoming blocked while an unfinished draft already exists.

- An order belongs to a customer.
- In a new order the state of the customer must be active.
- The screen shows how many orders a customer has.

### Overdue orders

The owner wants a reminder when an order has been waiting for approximately three days.

I have chosen exactly three days.

The available language can set a due date and flag overdue records, but cannot restrict overdue reminders to particular order states.

- An order is due 3 days after it was added.
- An order is marked on the screen when it is overdue.
- The screen shows the day an order is due.
- When an order is overdue I tell the outside shop owner.

The reminder should be meaningful rather than repeatedly nagging about orders that have already been posted.

- I cannot say: only remind the owner about orders that remain ordered or paid three days after submission.
- I cannot say: stop overdue reminders automatically once an order is posted or cancelled.
- I cannot say: send only one reminder per overdue order unless its status changes.
- I cannot say: calculate the reminder deadline from the submission time rather than the initial creation time.

## 4. Order items

An order item represents one product and the quantity of that product included in an order.

This is necessary because a customer might buy two lavender candles, three soaps and one gift set together.

Each item belongs to both an order and a product.

The customer specifically wants the price charged at the time of purchase to remain unchanged when product prices rise.

I have therefore chosen a separate unit price on each order item.

This is a snapshot of the selling price, not a live calculation from the product's current price.

An item has a quantity and unit price. Its line total is calculated by multiplying those values.

Quantities are whole numbers from 1 to 1000.

- Make me a class order item in the package wickandwash.
- An order item has a quantity and a unit price.
- The quantity is a number from 1 to 1000 with 0 decimal places.
- The unit price is a number from 0 to 1000 with 2 decimal places.
- The line total is the quantity times the unit price.

### Reducing stock when an item is added

The customer is particularly concerned about selling more products than are available.

When an order item is added, the corresponding product stock should decrease by the requested quantity.

The product's stock cannot go below zero.

The language can connect the item addition to a product stock-reduction action. If that action is refused, the item is not added.

This gives the starter app an important stock protection rule.

However, it reserves stock when an item is added, rather than when the complete order is submitted.

I have chosen that behaviour because it is the closest expressible way to protect stock from overselling.

- I can take stock from a product. The stock goes down by the quantity. Call it take.
- The stock must not go under 0.

The order item can now use that action when it is added.

- I keep a list of order items.
- I can add an order item to the list.
- I can change an order item in the list.
- The list is kept.
- The oldest order item comes first.
- An order item remembers the day and the time it was added.
- An order item belongs to an order.
- An order item belongs to a product.
- In a new order item the state of the product must be available.
- In a new order item the state of the order must be draft.
- When I add an order item I take the product with the quantity.

### Totals and item records

The order should show the number of items and their combined value.

The line total is calculated automatically from quantity and unit price.

The order total is the sum of its line totals.

The customer should never have to calculate this manually.

- The screen shows how many order items an order has.
- The screen shows the total of the line total of the order items an order has.
- The title of the screen is wickandwash Order Items.
- The screen shows the list of order items.
- Call the quantity Quantity ordered on the screen.
- Call the unit price Price charged per item on the screen.
- Call the line total Line total in pounds on the screen.
- After I add an order item the screen says Another lovely thing added to your order!
- After I change an order item the screen says Order item updated.

### Important stock and price limitations

The customer wants reliable stock, correct historical prices and the freedom to change an order before posting.

Those requirements need additional rules that cannot be fully described in the available language.

In particular, the language cannot copy a product's current price automatically into an order item.

It also cannot fully express how stock should be returned after cancellation or adjusted when quantities change.

These are important gaps, not optional polish.

- I cannot say: automatically copy the product's current selling price into the order item's unit price when the item is added.
- I cannot say: make the copied unit price read-only so customers cannot choose their own prices.
- I cannot say: preserve the original unit price permanently after the order is submitted, even when the product price changes later.
- I cannot say: prevent the shop owner from accidentally changing historical prices on completed orders.
- I cannot say: calculate and display one complete order total directly on the order record, including all its items.
- I cannot say: check available stock again when the order is submitted.
- I cannot say: reserve stock atomically when several customers attempt to buy the final available unit at the same time.
- I cannot say: automatically return reserved stock when an order is cancelled.
- I cannot say: return reserved stock when an unfinished draft is abandoned.
- I cannot say: adjust stock by the difference between old and new quantities when an order item is edited.
- I cannot say: allow customers to remove individual items before posting while restoring the corresponding stock.
- I cannot say: prevent changes to order items after an order is posted or cancelled.
- I cannot say: ensure that an order item always belongs to a product whose stock was successfully reduced.
- I cannot say: prevent an order from being submitted when its product stock reservations are incomplete.

These limitations must be addressed before the app can safely handle real customer purchases.

## 5. Payment handling

The customer wants card payments and Apple Pay.

The first version records order states and payment amounts, but the available language cannot connect to a payment provider.

A real shop needs to confirm that money was successfully received before an order is marked paid.

The payment amount must agree with the order total.

Payment confirmation should not depend on the customer claiming that they paid.

- I cannot say: accept secure online card payments through a payment provider.
- I cannot say: support Apple Pay on compatible devices.
- I cannot say: connect payment confirmation to the correct order.
- I cannot say: automatically mark an order paid only after the payment provider confirms successful payment.
- I cannot say: reject payments for cancelled or already paid orders.
- I cannot say: handle failed payments, duplicate payment notifications, refunds and partial refunds.
- I cannot say: calculate the outstanding balance by subtracting the amount paid from the order total.
- I cannot say: prevent an order from being posted when the amount paid is less than the order total.
- I cannot say: keep card details out of the app and let a secure payment provider handle them.

The owner should choose a payment provider before the real shop launches.

## 6. Discounts and seasonal offers

The customer mentioned possibly offering a Christmas discount code.

This is a future feature rather than a firm requirement for the starter app.

I have not introduced a discount class because the available language cannot express the essential rules for applying a code to an order.

A future discount should have a code, a reduction, an expiry date and rules about when it can be used.

The business should also preserve the actual discounted price charged on historical orders.

- I cannot say: create discount codes that reduce an order total by a fixed amount or percentage.
- I cannot say: set start dates, expiry dates, usage limits and minimum order amounts for discount codes.
- I cannot say: prevent expired or invalid discount codes from being used.
- I cannot say: preserve the exact discount applied to each historical order.

## 7. Tax and VAT

The customer is uncertain whether VAT applies to the business.

The app should not assume that the owner is VAT registered.

I have chosen prices in pounds without automatically adding VAT.

This is a starting assumption, not a determination of the business's tax obligations.

The owner should check their VAT registration position against current HMRC rules before accepting live payments.

The app should eventually support the appropriate treatment of tax if the business becomes VAT registered.

- I cannot say: configure whether wickandwash is VAT registered.
- I cannot say: calculate VAT according to the tax treatment of each product.
- I cannot say: issue VAT invoices where required.
- I cannot say: distinguish prices including VAT from prices excluding VAT.
- I cannot say: produce a VAT summary for accounting purposes.

## 8. Mobile shopping experience

The customer mainly uses a phone, and buyers are also expected to shop on their phones.

The visual style should feel warm, handmade and friendly.

I would choose soft cream backgrounds, muted lavender and sage accents, clear product photographs and large, easy-to-tap controls.

The business should feel like a small independent handmade shop rather than a complicated warehouse system.

The owner needs a straightforward view of products, customers, incoming orders, low stock and parcels waiting to be posted.

Buyers need a simple journey from browsing products to placing and paying for an order.

The available language provides screens for lists, but not detailed layouts, navigation or responsive design.

- I cannot say: make every screen responsive and comfortable to use on a small mobile phone.
- I cannot say: create a public storefront with product photographs, prices and descriptions.
- I cannot say: provide a shopping basket where customers can add several products and change quantities before checkout.
- I cannot say: create a guided checkout for delivery details, payment and order confirmation.
- I cannot say: give the owner a private dashboard showing low-stock products, unpaid orders and orders awaiting posting.
- I cannot say: use warm handmade styling with cream, lavender and sage colours.
- I cannot say: provide large touch-friendly buttons and clear mobile navigation.
- I cannot say: show a friendly empty-state message when there are no products or orders.
- I cannot say: provide an accessible experience with readable text, clear labels and keyboard support.

## 9. Friendly messages

The customer wants something cute when an order goes in.

I have chosen:

"Hooray! A little parcel of happiness is on its way!"

The starter app already has this message for adding an order.

For the finished shop, it should appear after successful submission, not merely after starting a draft.

The message should not imply that a parcel has already been posted.

The owner may want to change the wording later.

- I cannot say: display the order confirmation message only after the customer successfully submits their completed order.
- I cannot say: show the customer their order number, purchased items, total and payment status alongside the confirmation message.
- I cannot say: let the shop owner edit the confirmation message without changing the app.

## 10. Selling at the Saturday market

The customer sells both through Instagram and at the Saturday market.

That means stock must remain consistent across online and in-person sales.

The product stock and order records provide a foundation for this.

However, the available language cannot distinguish different sales channels or support a dedicated market checkout.

I would keep one shared stock quantity per product rather than separate quantities for Instagram and the market.

This is important because the owner's original problem is accidentally selling the same remaining item twice.

- I cannot say: record whether an order came from Instagram, the Saturday market or the online shop.
- I cannot say: provide a quick market-sale screen that records products, quantities and payment in one action.
- I cannot say: record cash and card payments separately.
- I cannot say: automatically keep market and online stock synchronized across simultaneous sales.
- I cannot say: reserve stock temporarily while a customer is checking out and release it if payment is abandoned.

## 11. Questions for the owner before launch

I have made the necessary starting choices rather than delaying the app with questions.

However, several decisions should be confirmed before the shop accepts real orders.

**Delivery:** Does the owner offer postage throughout the UK, local collection, or both? Should postage be a flat fee, based on order value, or calculated from parcel size?

**Payments:** Which payment provider should be used? Should market customers be able to pay in cash?

**Cancellations:** Should customers cancel their own orders, or should they request cancellation from the owner? How should refunds work after payment?

**Stock:** Should stock be reserved when an item enters the basket, when an order is submitted, or only after payment? How long should unpaid reservations last?

**Customer accounts:** Must every buyer register, or should guest checkout be allowed?

**Product photographs:** Should each product have one photograph or a gallery of several?

**VAT:** Is the business currently VAT registered, and what tax treatment applies to its products?

**Discounts:** Should the Christmas code give a percentage discount, a fixed reduction, or free delivery?

**Notifications:** Would the owner prefer email, phone notifications or both?

**Sales channels:** Should Instagram and market sales be entered manually, or should they connect to other selling systems?

These questions affect the real shopping experience, but they do not prevent the basic product, customer and order records from being created.

## 12. What the starter app should achieve

The first version of wickandwash should establish the business's core records.

It should maintain products with names, descriptions, prices, quantities, types and availability states.

It should allow the owner to add stock, publish products, retire products and identify low-stock items.

It should keep reusable customer records and allow customers to be marked as blocked.

It should maintain orders belonging to customers, track their progress through the defined states and prevent the normal posting action unless an order is marked paid.

It should record order items with quantities and prices, calculate line totals, and reduce product stock when items are added.

It should retain the lists, record when entries were added, show recent orders first, and mark overdue orders.

The customer explicitly needs reliable stock, historical pricing, payment safety and customer privacy. The expressible rules provide only part of that protection.

The starter app must therefore be treated as a business-management prototype, not a finished public ecommerce system.

## 13. What should happen next

The most important next step is to complete the purchasing rules.

Stock reservations, cancellation returns, price snapshots and order totals must work together reliably. Otherwise the owner could still oversell products or charge the wrong amount.

Next, customer authentication and administrator permissions must be added. Customers must not see other customers' information or change business records.

After that, secure online payments should be connected and verified before orders can progress to posting.

The public mobile storefront, product photographs, shopping basket, delivery options and customer order history can then be completed.

Finally, the owner can decide on discounts, VAT configuration, market checkout and additional notifications.

The goal is a small, dependable shop that removes the chaos without creating unnecessary work.

wickandwash should make it easy to know what has been made, what is available, who has ordered, what has been paid and what needs posting.

The business should be able to grow without losing track of the handmade details that make it special.
```
