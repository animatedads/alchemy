"""Days that the clock gives, from outside: python3 loan_check.py FOLDER
FOLDER is the python3 folder derived from examples/loans_essay.md.  Claude (Opus 5.6), 1 Jan 2027."""
import os
import sys
import tempfile
sys.path.insert(0, os.path.abspath(sys.argv[1]))
os.chdir(tempfile.mkdtemp())
from loan_list import LoanList
from rule_broken import RuleBroken


def check(words, good):
    print(('ok   ' if good else 'FAIL ') + words)
    if not good:
        sys.exit(1)


def refused(what, *given):
    try:
        what(*given)
    except RuleBroken as broken:
        return str(broken)
    return ''


store = LoanList()
store.clock = lambda: '2027-03-01 10:00:00'
one = store.add('Emma', '', '')
check('lent today, by the clock of the list', store.get(one).lent == '2027-03-01' and store.get(one).returned == '')
check('due 14 days after it was lent', store.due(one) == '2027-03-15')
check('a book is not taken back without a note', 'note must not be empty' in refused(store.act, one, 'takeback'))
check('and is not shelved before it is back', 'returned must not be empty' in refused(store.act, one, 'shelve'))
check('a day before it was lent is refused', 'collected must not be before' in refused(store.change, one, 'Emma', '2027-02-28', 'Good'))
store.change(one, 'Emma', '2027-03-01', 'Good')
store.clock = lambda: '2027-02-27 10:00:00'
check('a clock that went back is refused, and nothing is changed',
      'returned must not be before' in refused(store.act, one, 'takeback') and (store.get(one).state, store.get(one).returned) == (1, ''))
store.clock = lambda: '2027-03-09 23:59:59'
store.act(one, 'takeback')
check('returned today', store.get(one).returned == '2027-03-09')
store.clock = lambda: '2027-05-01 10:00:00'
store.change(one, 'Emma', '', 'Good')
check('a change leaves the days of the clock', (store.get(one).lent, store.get(one).returned) == ('2027-03-01', '2027-03-09'))
store.act(one, 'again')
check('and a day can become empty again', store.get(one).returned == '' and store.overdue(one))
again = LoanList()
check('a record of an earlier year can be read', again.count() == store.count() and [thing.lent for n, thing in again.all()] == ['2027-03-01'])
print('PASS days by the clock')
