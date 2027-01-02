"""Decisions by the customer's own rules, from outside: python3 rules_check.py FOLDER
FOLDER is the python3 folder derived from examples/credit_rules_essay.md.  The answers in
tests/rules_answers.txt are those of the real classes of oorexx_cornerman_rules 0.1-dev28
(RulesDesk, bodyFor), asked on this machine for an endpoint creditAccount with a gap in its
rules on purpose: a charity of 200 years or more.  No call goes over the network.  What must
follow is worked out here a second time.  Claude (Opus 5.6), 2 Jan 2027."""
import json
import os
import sys
import tempfile
folder = os.path.abspath(sys.argv[1])
book = {}
for line in open(os.path.join(os.path.dirname(os.path.abspath(__file__)), 'rules_answers.txt')):
    kind, years, said = line.split('|', 2)
    book[kind, int(years)] = json.loads(said)
sys.path.insert(0, folder)
os.chdir(tempfile.mkdtemp())
os.environ['RASENFALCON_KEY'] = 'a key that goes nowhere'
import known_api
from app import lists_of
from rule_broken import RuleBroken

KINDS = ('sole trader', 'company', 'charity')
WAITING, ACCEPTED, REFUSED = 1, 2, 3
asked = []


def carry(url, headers, body):
    assert url == 'https://cornerman.rasenfalcon.com/api/decide/creditAccount', url
    assert set(body) == {'parameters'} and set(body['parameters']) == {'kind', 'yearsTrading'}, body
    asked.append(body)
    return book[body['parameters']['kind'], body['parameters']['yearsTrading']]


def second(kind, years):
    if kind == 'charity' and years >= 200:
        return WAITING, None
    if years < 2:
        return REFUSED, 0
    if kind == 'charity':
        return WAITING, 1000
    return ACCEPTED, 2500 if years < 10 else 20000


store = lists_of(None)['applications']
store.rules = known_api.Decisions(known_api.RasenFalcon(1000, carry))
gaps = 0
for (kind, years) in book:
    state, limit = second(kind, years)
    number = store.add('somebody secret', years, KINDS.index(kind) + 1)          # it is decided by itself
    if store.get(number).state != state:
        sys.exit('FAIL %s of %d years: the state is %s' % (kind, years, store.get(number).state))
    try:
        store.act(number, 'set_limit')
        found = store.get(number).credit_limit
    except RuleBroken as broken:
        found = None
        gaps += 'did not decide (GAP)' in str(broken)
    if found != limit or (limit is None and store.get(number).credit_limit != 0):
        sys.exit('FAIL %s of %d years: the limit is %s' % (kind, years, found))
if 'secret' in json.dumps(asked) or len(asked) != 2 * len(book) or gaps != 1:
    sys.exit('FAIL what was asked')
print('%d applications decided as the rules say, %d gap in the rules changed nothing' % (len(book), gaps))
