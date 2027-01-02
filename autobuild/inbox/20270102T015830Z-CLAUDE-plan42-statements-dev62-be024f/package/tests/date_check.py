"""Days that are typed, and a permission for one value, from outside: python3 date_check.py FOLDER
FOLDER is the python3 folder derived from examples/work_experience_essay.md.
Claude (Opus 5.6), 1 Jan 2027."""
import io
import os
import re
import sys
import tempfile
from urllib.parse import urlencode
sys.path.insert(0, os.path.abspath(sys.argv[1]))
os.chdir(tempfile.mkdtemp())
from app import lists_of, make_site
from signin import Accounts, Scoped
from rule_broken import RuleBroken

L = lists_of(None)
mill, farm = L['employers'].add('The mill', 'mill@x.org'), L['employers'].add('The farm', 'farm@x.org')
plan = L['placements']
late, early = plan.add(mill, 'Shop', '2027-06-14', '2027-06-18', ''), plan.add(farm, 'Yard', '2027-03-01', '2027-03-05', '')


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


check('the list is in the order of the days', [n for n, thing in plan.all()] == [early, late])
check('21 days before 14 June is 24 May', plan.due(late) == '2027-05-24')
check('21 days before 1 March is 8 February', plan.due(early) == '2027-02-08')
for day in ('2027-02-29', '2027-13-01', '2027-6-1', '20270601', '2027-06-01T00', '2027-W10-1', 'June', '', '0001-01-01', '9999-12-31', '\u0662027-06-01', '2027-06-0\u0661'):
    check('no day: ' + ascii(day), refused(plan.add, mill, 'Shop', day, '2027-06-18', '') == 'the start must be a day, such as 2027-01-31')
check('not before the start', 'must not be before' in refused(plan.change, late, 'Shop', '2027-06-14', '2027-06-13', ''))
check('a day late in a leap year', plan.add(mill, 'Office', '2028-02-29', '2028-02-29', '') > 0)
plan.clock = lambda: '2027-05-24 23:59:59'
check('on the day it is due it is not overdue', not plan.overdue(late))
plan.clock = lambda: '2027-05-25 00:00:00'
check('the day after it is', plan.overdue(late))
plan.change(late, 'Shop', '2027-06-21', '2027-06-25', '')
check('and no longer when the start moves', not plan.overdue(late) and plan.due(late) == '2027-05-31')

# ---- the pages of an employer
accounts = Accounts(L, path=':memory:') if 'path' in Accounts.__init__.__code__.co_varnames else Accounts(L)
accounts.add('mill@x.org', 'employer', 'a long enough word', mill)
site, jar = make_site(L, accounts), ['']


def call(method, path, form=None, query=''):
    body, seen = urlencode(form or {}).encode(), {}
    environ = {'REQUEST_METHOD': method, 'PATH_INFO': path, 'QUERY_STRING': query, 'CONTENT_LENGTH': str(len(body)),
               'wsgi.input': io.BytesIO(body), 'HTTP_COOKIE': 'signin=' + jar[0]}
    text = b''.join(site(environ, lambda status, headers: seen.update(status=status, headers=headers))).decode()
    for name, value in seen['headers']:
        if name == 'Set-Cookie':
            jar[0] = value.split(';')[0].split('=', 1)[1]
    return seen['status'][:3], text


call('POST', '/logon', {'name': 'mill@x.org', 'password': 'a long enough word'})
status, text = call('GET', '/placements/')
check('the employer sees the day as people write it', '21 Jun 2027' in text and '31 May 2027' in text and 'Yard' not in text)
status, text = call('GET', '/placements/change', query='number=%d' % late)
check('the form has the report and nothing else', 'name="report"' in text and 'name="start"' not in text and 'name="place"' not in text)
token = re.search('name="token" value="([^"]+)"', text).group(1)
call('POST', '/placements/change', {'token': token, 'number': late, 'report': 'Came every day.', 'start': '2027-01-01', 'place': 'Elsewhere'})
now = plan.get(late)
check('the report is written', now.report == 'Came every day.')
check('and a start that no form asked for is not taken', now.start == '2027-06-21' and now.place == 'Shop')
call('POST', '/placements/change', {'token': token, 'number': early, 'report': 'Not mine.'})
check('the report of another employer is not there', plan.get(early).report == '')
accounts.add('office', 'staff', 'another long word')
jar[0] = ''     # another browser
call('POST', '/logon', {'name': 'office', 'password': 'another long word'})
status, text = call('GET', '/placements/change', query='number=%d' % late)
check('the office has the date field of the browser', '<input type="date" name="start" required value="2027-06-21">' in text)
token = re.search('name="token" value="([^"]+)"', text).group(1)
status, text = call('POST', '/placements/change', {'token': token, 'number': late, 'place': 'Shop', 'start': '2027-07-05', 'end': '2027-07-01', 'report': ''})
check('a wrong order is said on the page, and the form keeps what was typed', 'must not be before the start' in text and 'value="2027-07-05"' in text)
print('PASS days and a permission for one value')
