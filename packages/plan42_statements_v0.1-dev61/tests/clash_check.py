"""Nobody in two places at once, across the kinds of lesson: python3 clash_check.py FOLDER
FOLDER is the python3 folder derived from examples/school_rules_essay.md. The lists are used
as the app opens them. Claude (Opus 5.6), 1 Jan 2027."""
import os
import sys
import tempfile
import threading
sys.path.insert(0, sys.argv[1])
os.chdir(tempfile.mkdtemp())
from app import lists_of
from rule_broken import RuleBroken

L = lists_of(None)
checks = 0


def check(good, words):
    global checks
    checks += 1
    print(('ok   ' if good else 'FAIL ') + words)
    if not good:
        sys.exit(1)


def refused(what, *given):
    try:
        what(*given)
    except RuleBroken as broken:
        return str(broken)
    return ''


chem = L['subjects'].add('chemistry', 1, 2, 5, 2)
gym = L['subjects'].add('gym', 8, 3, 2, 0)
maths = L['subjects'].add('maths', 2, 1, 5, 0)
curie = L['teachers'].add('Marie', 'm@school.example', 1, 20)
bolt = L['teachers'].add('Usha', 'u@school.example', 8, 20)
euler = L['teachers'].add('Leo', 'l@school.example', 2, 20)
lab = L['rooms'].add('Lab 1', 2, 30)
small = L['rooms'].add('Lab 2', 2, 24)
hall = L['rooms'].add('Sports hall', 3, 60)
r12 = L['rooms'].add('Room 12', 1, 32)
c9 = L['cohorts'].add('9A', 9, 30)
c8 = L['cohorts'].add('8B', 8, 24)
mon1 = L['timeslots'].add('Mon 1', 1, 1)
mon2 = L['timeslots'].add('Mon 2', 1, 2)

first = L['lablessions'].add(chem, curie, lab, c9, mon1, '')
said = refused(L['lessons'].add, maths, euler, r12, c9, mon1, '')
check('a cohort cannot have two lessons' in said and 'there is lablession 1' in said, 'a cohort in the lab is not in maths at that time: ' + said)
said = refused(L['scienceexams'].add, chem, curie, small, c8, mon1, '')
check('a teacher cannot have two lessons' in said, 'a teacher of a lab lesson has no exam at that time: ' + said)
said = refused(L['lablessions'].add, chem, curie, small, c9, mon2, '')
check('at least the cohortsize' in said, '30 pupils do not fit in a lab for 24: ' + said)
said = refused(L['lablessions'].add, chem, euler, lab, c9, mon2, '')
check('teacherdepartment' in said, 'a maths teacher is not put on chemistry: ' + said)
L['lablessions'].add(chem, curie, small, c8, mon2, '')
L['gymlessons'].add(gym, bolt, hall, c9, mon2, '')
team = L['teams'].add(bolt, 'Netball A', 3)
said = refused(L['sportslots'].add, team, bolt, hall, mon2, '', 1)
check('cannot have two lessons' in said and 'there is gymlesson 1' in said, 'a sports slot does not clash with gym in the same hall: ' + said)
before = L['teachers'].get(curie).taught
check(before == 2 and L['cohorts'].get(c9).cohortscheduled == 2, 'what was refused counted nowhere')
L['lablessions'].close_one(first)
check(L['lessons'].add(maths, euler, r12, c9, mon1, '') > 0, 'when the lab lesson is closed the slot is free')

# ten timetablers at once want the same room in the same slot
won = []
tue = L['timeslots'].add('Tue 1', 2, 1)
people = [(L['teachers'].add('T%d' % i, 't%d@school.example' % i, 2, 20), L['cohorts'].add('C%d' % i, 9, 20)) for i in range(10)]


def want(teacher, cohort):
    mine = lists_of(None)
    try:
        mine['lessons'].add(maths, teacher, r12, cohort, tue, '')
        won.append(teacher)
    except RuleBroken:
        pass


crowd = [threading.Thread(target=want, args=pair) for pair in people]
[one.start() for one in crowd]
[one.join() for one in crowd]
check(len(won) == 1 and L['lessons'].count_of(tue, 'timeslots') == 1, 'ten at once want one room in one slot: %d got it' % len(won))
print('PASS clash: %d checks' % checks)
