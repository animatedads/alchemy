"""A rule with a condition, from outside: python3 when_check.py FOLDER
FOLDER is the python3 folder derived from examples/school_one_list_essay.md, which Gemini
wrote and Meta AI repaired. Claude (Opus 5.6), 1 Jan 2027."""
import os
import sys
import tempfile
sys.path.insert(0, os.path.abspath(sys.argv[1]))
os.chdir(tempfile.mkdtemp())
from app import lists_of
from rule_broken import RuleBroken

L = lists_of(None)
lab = L['rooms'].add('Lab 1', 2, 30)
gym = L['rooms'].add('Gym 1', 3, 60)
small = L['rooms'].add('Room 9', 1, 30)
slots = [L['slots'].add('Mon %d' % i, 1) for i in range(6)]
rab, usha = L['teachers'].add('Rab'), L['teachers'].add('Usha')
L['teachers'].act(rab, 'restrict')


def check(words, wanted, what, *given):
    try:
        what(*given)
        said = ''
    except RuleBroken as broken:
        said = str(broken)
    good = (wanted in said) if wanted else said == ''
    print(('ok   ' if good else 'FAIL ') + words + (': ' + said if said else ''))
    if not good:
        sys.exit(1)


add, change = L['sessions'].add, L['sessions'].change
check('a restricted teacher is not put on older girls gym', 'must be unrestricted when', add, slots[0], gym, rab, 'Year 11', 4, 3)
check('and may take an ordinary one', '', add, slots[0], gym, rab, 'Year 8', 1, 3)
check('which cannot become the other afterwards', 'must be unrestricted when', change, 1, 'Year 8', 4, 3)
check('but can get another title', '', change, 1, 'Year 8 gym', 1, 3)
check('another teacher may', '', add, slots[1], gym, usha, 'Year 11', 4, 3)
check('the condition may be about the thing itself, without its name', 'room need must be gym when', add, slots[2], lab, usha, 'Year 11', 4, 2)
check('an exam needs a large room', 'at least 40 when', add, slots[3], small, usha, 'Biology', 2, 1)
check('a class does not', '', add, slots[3], small, usha, 'Maths', 1, 1)
