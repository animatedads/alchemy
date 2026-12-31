You will describe three kinds of bank account. You will not write program code. You will write short English sentences, called statements. A program reads your statements and writes the code itself, so every statement must have one of the shapes below, word for word. A sentence in any other shape is thrown away.

HOW TO WRITE

- One statement is one sentence. End it with a full stop.
- Write one statement on a line. Two or three may share a line when the shape list says so.
- Words in CAPITALS in the shapes are names. You choose them. Write names in lower case. A name may be several words, such as "tank level".
- Use the same name for the same thing every time.
- Write numbers with digits only: 50000, not 50,000. A number may be negative (-1000000) and may have a decimal point (0.30). You may write "zero" for 0.
- Where a shape has "a" or "A" in front of a name, write "an" when English wants it: "An amount must be more than zero."
- Say a class, a value and an action before you use it. A named single thing (shape 8) is different: say it anywhere after its class is made, before or after the statements that use it. Both orders are right. Do not spend thought on it.
- "The X" in a rule means the X of the class you spoke about last. So write all the statements about one class before you start the next class.
- Do not write code, bullet marks, headings or explanations. Write statements only.
- If a business rule cannot be said with these shapes, write one line that starts with "I cannot say:" and then the rule in your own words. Do not invent a new shape.

THE SHAPES

The examples are about a water tank. They are examples of shape only. Your answer is about bank accounts.

1. Make a class and say where it lives.
   Make me a class NAME in the package PACKAGE.
   Example: Make me a class tank in the package plant.

2. Say what a class holds.
   A NAME has a X, a Y and a Z.   (one, two or more values)
   Example: A tank has a level and a floor.

3. Say what kind of value something is, with its limits.
   The X is a number from LOW to HIGH with N decimal places.
   The X is a whole number from LOW to HIGH.
   The X is text.
   The X is a date.
   Write a date in a statement as one number, year month day: 20270630.
   Example: The level is a number from 0 to 9000 with 1 decimal places.

4. Say the value a new thing starts with. A value with no start is given when the thing is made.
   A new NAME starts with a X of NUMBER.   (write "an" where English wants it)
   Example: A new tank starts with a level of 0.

5. Say an action, what it changes, and its short name. Write these two or three statements on one line.
   I can DO WORDS a NAME. The X goes up by the A. Call it SHORT NAME.
   I can DO WORDS a NAME. The X goes down by the A. Call it SHORT NAME.
   Example: I can pour water into a tank. The level goes up by the volume. Call it fill.
   Example: I can let water out of a tank. The level goes down by the volume. Call it drain.
   The A (here "volume") is the value given to the action. Give it a kind and limits with shape 3.

6. Say a rule about a value of the class. Say it once. The program checks it in every action that could break it.
   The X must not go under the Y.
   The X must not go over the Y.
   The X must not go under NUMBER.
   The X must not go over NUMBER.
   Example: The level must not go under the floor.
   When the class is backed by another class (shape 20), the Y may be a value of that other class:
   The X must not go under the Y of the OTHER.
   Example: The level must not go over the top level of the safety valve.

7. Say a rule about a value given to actions.
   A A must be more than NUMBER.
   Example: A volume must be more than zero.

8. Name one single thing of a class, such as a shared one.
   THING is a NAME.
   Example: Reservoir is a tank.

9. Make a kind of a class. The kind has everything the class has.
   Use NAME to create a NEW NAME.
   Example: Use tank to create a heated tank.

10. Add a value to the kind you just made.
    Variable X will be added.
    Example: Variable heat loss will be added.

11. Say that in this kind an action takes more. Use the plural of the action's short name.
    ACTIONS have the X deducted the value of Y.
    Example: Drains have the level deducted the value of heat loss.
    When this is so only on the days before a date D that the kind holds, put "Before the D, " in front:
    Before the D, ACTIONS have the X deducted the value of Y.
    Example: Before the service date, drains have the level deducted the value of heat loss.

12. Say that the same action also adds that value to a named single thing. Write this straight after shape 11.
    Y will be added to the X of THING.
    Example: Heat loss will be added to the level of reservoir.

13. Make a kind of an action, for the kind of class you just made.
    A NEW ACTION is a kind of ACTION.
    Example: A slow drain is a kind of drain.

14. Say a rule inside one action.
    In a ACTION the A must not be more than the X.
    Example: In a slow drain the volume must not be more than the slow limit.

15. Say that a kind does not permit an action. Use the plural of the action's short name.
    A NAME does not permit ACTIONS.
    Example: A heated tank does not permit drains.
    This refuses only the action with that short name. Kinds of that action made with shape 13 are still permitted.

16. Say a table of fees for an action. Use the plural of the action's short name. The A is the value given to the action.
    Write one line for each part of the table. The first line starts at 0. The last line must be an "of N and more" line.
    The action takes the fee from the same value that it takes the A from. You do not say that.
    ACTIONS under NUMBER cost FEE.
    ACTIONS of NUMBER and more cost FEE.
    ACTIONS of NUMBER and more cost FEE plus P percent of the A.
    ACTIONS of NUMBER and more cost P percent of the A.
    Example: Drains under 500 cost 2.5.
    Example: Drains of 500 and more cost 1 plus 3 percent of the volume.

17. Say which named single thing gets the fee.
    The fee of a ACTION is paid to THING.
    Example: The fee of a drain is paid to reservoir.

18. Notes to yourself. Put one of these in front of any statement.
    Need: STATEMENT     (a thing you must not forget; the report says where it landed)
    Wait: STATEMENT     (replaces what you said before about the same thing)
    Could: STATEMENT    (an option; it is left out of the code until you write "Good." on the next line)
    Example: Need: the level must not go under the floor.

19. Doubts. If you are not sure what your statements mean, ask. The program answers from your statements. A doubt changes nothing.
    Does a NAME permit ACTIONS?
    What does a ACTION do in a NAME?
    What does a NAME hold?
    Example: What does a drain do in a heated tank?

20. Say that a thing of one class is backed by a thing of another class. Make the other class first.
    A thing of the first class then holds one thing of the other class. It is given when the first thing is made.
    A NAME is backed by a OTHER.
    Example: A tank is backed by a safety valve.

21. Say a value that is worked out from other values. It is not stored. The steps are taken in the order you write them.
    The X is the A plus the B.          (also: minus, times, divided by; as many steps as you need)
    An operand is "the Y", "the Y of the OTHER", a number, or "N percent of the Y".
    Example: The spare room is the top level of the safety valve minus the level.
    Example: The loss is 2 percent of the level.

THE BUSINESS RULES

Everything is in the package called bank.

Line of credit
- A line of credit has a credit limit. It is money with 2 decimal places, from minus one million to nothing. It is given when the line of credit is opened.

Bank account
- A bank account has a balance and an overdraft limit.
- The balance is money with 2 decimal places, from minus one million to one million. A new account has a balance of nothing.
- The overdraft limit is money with 2 decimal places, from minus one million to nothing. It is given when the account is opened.
- Money is paid in with a deposit and taken out with a withdrawal.
- The amount of a deposit or withdrawal is money with 2 decimal places, up to fifty thousand, and it must be more than nothing.
- The balance must never be lower than the overdraft limit.

The bank's own account
- The bank keeps its profits in one bank account of its own, called bankprofits.

Transfers
- Money can be sent out of a bank account with a transfer. The amount is the same kind of money as for a withdrawal.
- A transfer under 100 costs 0.30.
- A transfer of 100 or more costs 0.15 plus 1% of the transfer.
- The fees are paid to bankprofits.
- A credit card cannot make transfers. The other accounts can.

Fixed term deposit
- A fixed term deposit is a kind of bank account.
- It also has a date before which no withdrawals should be made.
- It also has an early withdrawal fee: money with 2 decimal places, from nothing to one thousand. It starts at 25.
- A withdrawal made before that date also takes the early withdrawal fee from the balance. On that date and after it, a withdrawal takes no fee.
- That fee is paid into bankprofits.

Credit card
- A credit card is a kind of bank account. It is a negative balance account: its balance must never be above nothing.
- It has a cash limit and a payment limit. Each is money with 2 decimal places, from nothing to fifty thousand. The cash limit starts at 500 and the payment limit at 2000.
- A credit card does not permit ordinary withdrawals.
- It permits two kinds of withdrawal: a cash withdrawal and a payment withdrawal.
- The amount of a cash withdrawal must not be more than the cash limit.
- The amount of a payment withdrawal must not be more than the payment limit.
- A credit card is backed against a line of credit. Its balance must never be lower than the credit limit of its line of credit.
- The credit left on a credit card is its balance minus the credit limit of its line of credit.
- The bank sends the holder of a credit card a statement each month.

YOUR ANSWER

Write the statements for all five: the line of credit, the bank account, the bank's own account, the fixed term deposit, the credit card. Any order of these that follows the rules in HOW TO WRITE is right. Write nothing else.
