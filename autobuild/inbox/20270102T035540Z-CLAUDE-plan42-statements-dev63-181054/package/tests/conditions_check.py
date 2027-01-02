"""A rule with two conditions, from outside: python3 conditions_check.py FOLDER
FOLDER is the python3 folder derived from examples/two_conditions.p42.  Claude (Opus 5.6), 1 Jan 2027."""
import os
import sys
import tempfile
sys.path.insert(0, os.path.abspath(sys.argv[1]))
os.chdir(tempfile.mkdtemp())
from lesson_list import LessonList
from teacher_list import TeacherList
from rule_broken import RuleBroken

teachers = TeacherList()
free, strict = teachers.add('Usha', 1), teachers.add('Rab', 2)
for teacher in (free, strict):
    for kind in (1, 2, 3):
        for year in range(7, 14):
            lessons = LessonList(teachers, path=':memory:')
            try:
                lessons.add(teacher, 'x', kind, year)
                taken = True
            except RuleBroken as broken:
                taken = False
            if taken == (teacher == strict and kind == 3 and year > 9):
                print('FAIL', teacher, kind, year, taken)
                sys.exit(1)
lessons = LessonList(teachers)
one = lessons.add(strict, 'Gym', 3, 9)
for work in (lambda: lessons.change(one, 'Gym', 3, 10), lambda: (lessons.add(free, 'Gym', 3, 12), teachers.change(free, 'Usha', 2))):
    try:
        work()
        print('FAIL a change went round the rule')
        sys.exit(1)
    except RuleBroken:
        pass
print('PASS two conditions: 42 cases, and a change from each side')
