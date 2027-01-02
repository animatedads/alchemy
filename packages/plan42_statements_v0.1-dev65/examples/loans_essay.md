# The book room

A book goes out for two weeks. Nobody types the day: it is the day of the clock. A book that is back has a note on its state first.

- Make me a class loan in the package library.
- A loan has a title, a lent, a returned, a collected, a note and a state.
- The title is text from 1 to 60 letters.
- The lent is a date.
- The returned is a date.
- The collected is a date, or empty.
- The note is text from 0 to 200 letters.
- The state is one of out, back and shelved.
- A new loan starts with a lent of today.
- A new loan starts with a returned of empty.
- A new loan starts with a state of out.
- The returned must not be before the lent.
- The collected must not be before the lent.
- I can take back a loan. The returned becomes today. The state becomes back. Call it takeback.
- I can lend a loan again. The returned becomes empty. The state becomes out. Call it again.
- I can shelve a loan. The state becomes shelved. Call it shelve.
- In a takeback the state must be out.
- In a takeback the note must not be empty.
- In an again the state must be back.
- In a shelve the returned must not be empty.
- I keep a list of loans.
- I can add a loan to the list. I can change a loan in the list. I can close a loan in the list.
- The list is kept.
- The list is in the order of the title.
- A loan is due 14 days after the lent.
- A loan is marked on the screen when it is overdue.
- The screen shows the day a loan is due.
- A loan is not overdue when the state is back.
- The title of the screen is Loans.
- The screen shows the list of loans.
- I can find a loan by the title.
