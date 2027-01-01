"""What works by itself, from outside the derived tests: python3 by_itself_check.py SHOP REVIEWS
SHOP and REVIEWS are the python3 folders derived from examples/by_itself_essay.md and /tmp reviews
with 'When I add a review I check it.'  Claude (Opus 5.6), 1 Jan 2027; the questions are Meta AI's."""
import os
import subprocess
import sys

SHOP = r'''
import html, io, sys
from urllib.parse import urlencode
from app import INSIDE, PAGES, lists_of, make_site
from signin import Accounts, Person, Scoped
from scope import RULES
from rule_broken import RuleBroken
import product_web, order_product_web
lists = lists_of(None)
p = lists['products']
def check(good, words):
    print(('ok   ' if good else 'FAIL ') + words)
    if not good: sys.exit(1)
owner = Scoped(p, Person('ann', 'owner'))
check(not owner.may('sell') and not owner.may('return_') and owner.may('restock'), 'the owner may restock and not sell by hand')
check([a[0] for a in product_web.PAGE.actions if a[0] in ('sell', 'return_')] == [], 'the page has no button for it')
check(INSIDE == ('order_products',) and 'order_products' in [a for a, n, m in PAGES], 'the order products are reached from an order and are not in the menu')
'''
REVIEWS = r'''
import sys
from review_list import *
calls = []
store = ReviewList(':memory:')
def carry(url, headers, body):
    calls.append(1)
    return {'content': [{'type': 'text', 'text': 'rude'}]}
store.api.carry = carry
for i in range(1, 53):
    store.add('review %d' % i, 'somebody')
good = len(calls) == 50 and store.count() == 52 and store.get(51).state == store.get(52).state == 1 and store.get(50).state != 1 and 'tomorrow' in store.said
print(('ok   ' if good else 'FAIL ') + 'review 51 of a day is kept, waits, is not sent, and that is said')
sys.exit(0 if good else 1)
'''
bad = 0
for folder, code in zip(sys.argv[1:3], (SHOP, REVIEWS)):
    done = subprocess.run([sys.executable, '-c', code], cwd=folder, env=dict(os.environ, ANTHROPIC_API_KEY='none', PYTHONPATH='.'), capture_output=True, text=True)
    print(done.stdout + done.stderr[-600:])
    bad += done.returncode != 0
sys.exit(1 if bad else 0)
