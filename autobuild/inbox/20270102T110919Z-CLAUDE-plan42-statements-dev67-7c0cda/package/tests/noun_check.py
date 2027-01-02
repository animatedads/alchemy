"""Whatever a customer calls the things, the derived code stands: python3 noun_check.py [WORKFOLDER [NOUN ...]]
One essay with two lists, a log on and a clash rule, with each noun in turn for the people, and
for the things. Each must be derived and pass its tests in python3 and ooRexx. Proposed by the
free-coder chat (REQ-00018707). Claude (Opus 5.6), 1 Jan 2027."""
import concurrent.futures
import os
import shutil
import subprocess
import sys
import tempfile

here = os.path.dirname(os.path.abspath(__file__))
plan = os.path.join(here, '..', 'bin', 'plan42.rex')
work = os.path.abspath(sys.argv[1]) if len(sys.argv) > 1 else tempfile.mkdtemp()
os.makedirs(work, exist_ok=True)
NOUNS = ('person page column owner scoped account accounts app look scope signin database known string array time date check value '
         'number text label table list set stream directory object method class package queue relation bag file test item user role '
         'store session error button screen field row rule thing box form choice note member customer order index key name random '
         'socket calendar email code type token operator statistics select signal platform site json html message alarm ticker '
         'monitor pointer buffer routine event import guard refused action number place part line map input output print').split()
TEXT = """Make me a class NOUN in the package shop.
A NOUN has a full name and an email.
The full name is text from 1 to 40 letters.
The email is text from 3 to 60 letters.
I keep a list of NOUNs.
I can add a NOUN to the list.
I can close a NOUN in the list.
The list is kept.
The list is in the order of the full name.
The screen shows the list of NOUNs.
I can find a NOUN by the full name.
Make me a class jar in the package shop.
A jar has a colour and a state.
The colour is text from 1 to 20 letters.
The state is one of open and shut.
A new jar starts with a state of open.
I can shut a jar. The state becomes shut. Call it shut.
I keep a list of jars.
I can add a jar to the list.
I can change a jar in the list.
The oldest jar comes first.
The list is kept.
The screen shows the list of jars.
A jar belongs to a NOUN.
The app needs a log on.
The accounts are kept in the database.
A NOUN logs on with the email.
Only the manager can add, change and shut a jar.
Only the manager can manage a NOUN.
A NOUN sees only the jars of the NOUN.
"""


def one(noun):
    """A noun for the people; or field:WORD, a word for a value of a jar."""
    folder = os.path.join(work, noun.replace(':', '_'))
    shutil.rmtree(folder, ignore_errors=True)
    os.makedirs(folder)
    text = TEXT.replace('NOUN', noun)
    if noun.startswith('field:'):
        word = noun[6:]
        text = TEXT.replace('NOUN', 'member').replace('The colour is', 'The %s is a number from 1 to 90 with 0 decimal places.\nThe colour is' % word, 1).replace('has a colour and', 'has a colour, a %s and' % word)
    if noun.startswith('action:'):
        text = TEXT.replace('NOUN', 'member').replace('Call it shut.', 'Call it %s.' % noun[7:]).replace('add, change and shut a jar', 'add, change and %s a jar' % noun[7:])
    with open(folder + '/it.p42', 'w') as f:
        f.write(text)
    done = subprocess.run(['rexx', plan, folder + '/it.p42', folder + '/out', 'python3,oorexx', 'run'], capture_output=True, text=True)
    bad = [line for line in done.stdout.split('\n') if ('FAILED' in line and line.startswith('TEST')) or line.startswith('  ?')]
    return noun, done.returncode, bad


FIELDS = ('number order group rank condition range key index limit value values default time date year class check owner plural said store '
          'added due closed marked count all get of find where act add change remove close name next things row column table select '
          'from to read lead release system interval percent size length position type id text title label status kind db path outside clock '
          'person page api link note mark reverse items left right last first empty at').split()
ACTIONS = ('release read open check cancel order lock return pay print set get find all of count next start stop send copy class import refuse '
           'reply call raise drop exit init new run save load select update insert index marked act may must see done said put test').split()
nouns = sys.argv[2:] or sorted(set(NOUNS)) + ['field:' + word for word in sorted(set(FIELDS))] + ['action:' + word for word in sorted(set(ACTIONS))]
faults = refused = 0
with concurrent.futures.ThreadPoolExecutor(4) as pool:
    for noun, code, bad in pool.map(one, nouns):
        if code == 2:
            refused += 1
            print('refused ', noun, *bad[:1])
        elif code or bad:
            faults += 1
            print('FAULT   ', noun, code, *bad[:3])
print('%d words: %d refused with a reason, %d faults' % (len(nouns), refused, faults))
sys.exit(1 if faults else 0)
