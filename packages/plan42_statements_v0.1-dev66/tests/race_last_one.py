"""Four buyers and one last candle, 20 times; then a database that fails halfway.

Found by 6.3 Astra, 1 Jan 2027, on the shop made from its own essay.
Run:  python3 race_last_one.py FOLDER_OF_THE_SHOP EMPTY_FOLDER
"""
import sys, os, threading, multiprocessing as mp; sys.dont_write_bytecode=True; sys.path.insert(0,sys.argv[1]); os.chdir(sys.argv[2])
from product_list import *; from customer_list import *; from order_list import *; from order_line_list import *
def shop():
    P=ProductList(); C=CustomerList(); O=OrderList(C); return P,C,O,OrderLineList(O,P)
def setup(stock):
    global n; n=globals().get('n',0)+1; os.chdir(sys.argv[2]); os.makedirs('r%d'%n); os.chdir('r%d'%n)
    P,C,O,L=shop(); p=P.add('lavender','',8.5,1); P.act(p,'publish'); P.act(p,'restock',stock); b=C.add('Bob','b@x.uk','1 Road'); return p,O.add(b,''),O.add(b,'')
def buy(gate,p,o,q):
    P,C,O,L=shop(); gate.wait()
    try: L.add(o,p,1,8.5); q.put('bought')
    except RuleBroken: q.put('refused')
    except Exception as e: q.put(type(e).__name__+': '+str(e))
if __name__=='__main__':
    ctx=mp.get_context('fork'); bad=0; odd=set()
    for i in range(20):
        p,o1,o2=setup(1); gate=ctx.Barrier(4); q=ctx.Queue()
        js=[ctx.Process(target=buy,args=(gate,p,o,q)) for o in (o1,o2,o1,o2)]
        [j.start() for j in js]; got=[q.get() for j in js]; [j.join() for j in js]
        odd|={g for g in got if g not in('bought','refused')}
        if got.count('bought')!=1: bad+=1
    print('last candle, 4 buyers, 20 rounds: sold more or less than once in', bad, odd or '')
    p,o1,o2=setup(5); P,C,O,L=shop(); run=L._run
    def broke(sql,*a):
        if sql.startswith('INSERT'): raise OSError('disk full')
        return run(sql,*a)
    L._run=broke
    try: L.add(o1,p,2,8.5)
    except OSError: pass
    P,C,O,L=shop(); print('database failure after the stock was taken: stock', P.get(p).stock, 'of 5, lines', L.count())
