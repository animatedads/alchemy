"""The VAT of an order, from outside: python3 vat_check.py FOLDER
FOLDER is a python3 folder derived from examples/vat_*.  With PLAN42_VAT, the folder of the
package oorexx_cornerman_vat (and its packages on REXX_PATH), its own classes answer and no
call goes over the network; without it, answers of those classes that were written down
(tests/vat_answers.json).  Each amount is worked out here a second time, in exact decimals.
Claude (Opus 5.6), 1 Jan 2027."""
import json
import os
import random
import subprocess
import sys
import tempfile
from decimal import ROUND_DOWN, ROUND_HALF_UP, Decimal
folder = os.path.abspath(sys.argv[1])
here = os.path.dirname(os.path.abspath(__file__))
vat = os.environ.get('PLAN42_VAT')
book = os.path.join(here, 'vat_answers.json')
written = json.load(open(book)) if os.path.exists(book) else {}
sys.path.insert(0, folder)
os.chdir(tempfile.mkdtemp())
os.environ['RASENFALCON_KEY'] = 'a key that goes nowhere'
import known_api
from app import lists_of

asked = []


def carry(url, headers, body):
    """In the place of the call over https."""
    assert url == 'https://cornerman.rasenfalcon.com/api/vat/invoice'
    name = json.dumps(body, sort_keys=True)
    asked.append(body)
    if vat:
        with open('q.json', 'w') as out:
            out.write(json.dumps(body))
        said = subprocess.run(['rexx', 'bin/vat.rex', 'invoice', os.path.abspath('q.json')], cwd=vat, capture_output=True, text=True).stdout
        written[name] = json.loads(said)
    return written[name]


def second(body):
    """The same amount, by the rule as the notice and the authority give it."""
    exact = {}
    for line in body['lines']:
        rate = Decimal(str(line['rate']))
        amount = Decimal(str(line['price'])) * line['quantity']
        exact[rate] = exact.get(rate, 0) + (amount * rate / (100 + rate) if body['prices'] == 'GROSS' else amount * rate / 100)
    cent = Decimal('0.01')
    if body['country'] != 'GB':
        return sum(one.quantize(cent, ROUND_HALF_UP) for one in exact.values())
    return sum(exact.values()).quantize(cent, ROUND_DOWN if method == 'TOTAL_DOWN' else ROUND_HALF_UP)


L = lists_of(None)
orders, products, lines = L['orders'], L['products'], L['order products']
orders.clock = lambda: '2027-01-01 12:00:00'
orders.falcon = known_api.RasenFalcon(1000, carry)
method = 'TOTAL_DOWN' if 'TOTAL_DOWN' in open(os.path.join(folder, 'order_list.py')).read() else ''
chance = random.Random(42)
goods = [products.add('thing %d' % i, chance.randint(1, 5000) / 100, chance.choice((0, 5, 20))) for i in range(12)]
for i in range(20):
    number = orders.add('somebody')
    for k in range(chance.randint(1, 6)):
        lines.add(number, chance.choice(goods), chance.randint(1, 9))
    orders.act(number, 'tax')
    wanted = second(asked[-1])
    if Decimal(str(orders.get(number).vat)) != wanted or 'somebody' in json.dumps(asked[-1]):
        print('FAIL', asked[-1], orders.get(number).vat, wanted)
        sys.exit(1)
if vat and len(sys.argv) > 2:
    json.dump(written, open(book, 'w'), indent=0, sort_keys=True)
print('PASS VAT: 20 orders,', asked[0]['country'], asked[0]['prices'], method or 'nearest', '(the classes of oorexx_cornerman_vat)' if vat else '(answers written down)')
