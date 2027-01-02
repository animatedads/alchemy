"""A teacher sees where the own lesson is, and no list of rooms: python3 names_check.py FOLDER
FOLDER is the python3 folder derived from examples/timetable.p42. Claude (Opus 5.6), 1 Jan 2027."""
import io
import os
import sys
import tempfile
from urllib.parse import urlencode
sys.path.insert(0, sys.argv[1])
os.chdir(tempfile.mkdtemp())
from app import lists_of, make_site
from rule_broken import RuleBroken
from signin import Accounts, Person, Scoped

L = lists_of(None)
ada = L['teachers'].add('Ada Ash', 'ada@school.example', 1, 2)
bea = L['teachers'].add('Bea Birch', 'bea@school.example', 1, 30)
sub = L['subjects'].add('Chemistry', 1, 2)
room = L['rooms'].add('Lab 1', 2, 30)
group = L['cohorts'].add('9A', 9, 30)
slots = [L['timeslots'].add(n, 1, i + 1) for i, n in enumerate(('Mon 1', 'Mon 2', 'Mon 3'))]
one = L['lessons'].add(sub, ada, room, group, slots[0], '')
two = L['lessons'].add(sub, bea, room, group, slots[1], '')
accounts = Accounts(L, rounds=1000)
accounts.add('ada@school.example', 'teacher', 'a long password 1', ada)
accounts.add('tess', 'timetabler', 'a long password 2')
site = make_site(L, accounts)


def call(method, path, form=None, cookie=''):
    body = urlencode(form or {}).encode()
    got = {}
    out = b''.join(site({'REQUEST_METHOD': method, 'PATH_INFO': path, 'QUERY_STRING': '', 'CONTENT_LENGTH': str(len(body)), 'CONTENT_TYPE': 'application/x-www-form-urlencoded',
                         'wsgi.input': io.BytesIO(body), 'HTTP_HOST': 'x', 'HTTP_COOKIE': cookie, 'REMOTE_ADDR': '127.0.0.1'}, lambda s, h: got.update(status=s, headers=h)))
    return got['status'], dict(got['headers']), out.decode()


def enter(name, password):
    return 'signin=' + accounts.log_on(name, password)


def check(good, words):
    print(('ok   ' if good else 'FAIL ') + words)
    if not good:
        sys.exit(1)


page = call('GET', '/lessons/', cookie=enter('ada@school.example', 'a long password 1'))[2]
check(all(w in page for w in ('Chemistry', 'Lab 1', '9A', 'Mon 1')), 'the own lesson has the names of its subject, room, group and time')
check('Mon 2' not in page and 'Bea' not in page and 'href="/rooms/"' not in page, 'and nothing of another teacher, nor the list of rooms')
me = Scoped(L['lessons'], Person('ada', 'teacher', ada))
for number, slot, words in ((two, 'owners3', 'the room of a lesson of another is not said'), (one, '_raw', 'no other part of the list is asked for')):
    try:
        said = me.called(number, slot, 'name')
    except (RuleBroken, AttributeError, ValueError):
        said = ''
    check(said == '', words)
check(me.called(one, 'owners2', 'full_name') == '', 'the name of a person is not given this way')
page = call('GET', '/lessons/', cookie=enter('tess', 'a long password 2'))[2]
check('<details class="pages"><summary>Lessons</summary>' in page and page.count('<nav') == 1, 'six pages are a menu that opens')
# what was right when it was added, and the world moves round it
def moved(what, *given):
    try:
        what(*given)
    except RuleBroken as broken:
        return str(broken)
    return ''


check('lesson 1 is there' in moved(L['cohorts'].change, group, '9A', 9, 36), 'a group does not grow past the room of a lesson it has')
check('lesson 1 is there' in moved(L['rooms'].change, room, 'Lab 1', 1, 30), 'a lab with a chemistry lesson does not become a classroom')
check(moved(L['cohorts'].change, group, '9A', 9, 29) == '' and moved(L['rooms'].change, room, 'Lab 1', 2, 40) == '', 'a change that breaks nothing is done')
check(moved(L['teachers'].act, bea, 'rest') == '' and L['lessons'].away(two) == ['Teacher: leave'] and L['lessons'].away(one) == [], 'a teacher may go on leave, and the lesson is marked')
page = call('GET', '/lessons/', cookie=enter('tess', 'a long password 2'))[2]
check(page.count('Teacher: leave') == 1 and page.count('class="marked"') == 1, 'the page says which lesson needs cover')
check('>Pupil groups</a>' in page and '>Cohorts</a>' not in page, 'the menu calls a page what its title says')
L['lessons'].add(sub, ada, room, group, slots[2], '')
late = L['timeslots'].add('Tue 1', 2, 1)
try:
    L['lessons'].add(sub, ada, room, group, late, '')
    check(False, 'a teacher stops at the own maximum')
except RuleBroken as broken:
    check('maximum periods' in str(broken), 'a teacher stops at the own maximum: ' + str(broken))
L['lessons'].close_one(one)
check(L['lessons'].add(sub, ada, room, group, late, '') > 0, 'a closed lesson gives the period back')
