# reference.py COUNT SEED > math.txt
# An independent witness for CilMath.cls: mpmath (arbitrary precision, not the C library) works out each function
# with 600 bits and more, and the result is rounded once to the nearest float32 or float64, a tie to even.
# Line: name|bytes|bits of a (hex)|bits of b (hex, or -)|bits of the result (hex)
# Architecture: Tom Dyer.  Code: Claude (Fable 5.2).
import sys, random, struct
from fractions import Fraction
import mpmath
from mpmath import mp, mpf
count=int(sys.argv[1]); random.seed(int(sys.argv[2]))
def parts(bits,n):
    f,bias,top=(52,1023,2047) if n==8 else (23,127,255)
    s=bits>>(8*n-1); e=(bits>>f)&top; m=bits&((1<<f)-1)
    if e==top: return ('I' if m==0 else 'N',s,None)
    if e==0:
        if m==0: return ('Z',s,Fraction(0))
        v=Fraction(m)*Fraction(2)**(1-bias-f)
    else: v=Fraction(m+(1<<f))*Fraction(2)**(e-bias-f)
    return ('F',s,-v if s else v)
def tofloat(fr,n):
    f,bias,top=(52,1023,2047) if n==8 else (23,127,255)
    sign=0
    if fr<0: sign=1<<(8*n-1); fr=-fr
    if fr==0: return sign
    p=f+1; low=1-bias-f
    e=fr.numerator.bit_length()-fr.denominator.bit_length()-p
    while True:
        q=fr/Fraction(2)**e
        if q>=(1<<p): e+=1; continue
        if q<(1<<(p-1)) and e>low: e-=1; continue
        break
    if e<low: e=low; q=fr/Fraction(2)**e
    w=q.numerator//q.denominator; r=q-w
    if r>Fraction(1,2) or (r==Fraction(1,2) and w%2==1): w+=1
    if w>=(1<<p): w//=2; e+=1
    field=e+bias+f
    if w<(1<<(p-1)): return sign+w
    if field>=top: return sign+(top<<f)
    return sign+(field<<f)+w-(1<<f)
def exact(v):
    m,e=int(v.man),int(v.exp)
    fr=Fraction(m)*Fraction(2)**e
    return -fr if v<0 else (fr if v.man>=0 and v>=0 else fr)
def frac(v):   # an mpf -> Fraction
    s,m,e,bc=v._mpf_
    fr=Fraction(int(m))*Fraction(2)**int(e)
    return -fr if s else fr
funcs={'Exp':mpmath.exp,'Log':mpmath.log,'Log2':lambda x:mpmath.log(x)/mpmath.log(2),'Log10':lambda x:mpmath.log(x)/mpmath.log(10),
 'Sin':mpmath.sin,'Cos':mpmath.cos,'Tan':mpmath.tan,'Asin':mpmath.asin,'Acos':mpmath.acos,'Atan':mpmath.atan,
 'Sinh':mpmath.sinh,'Cosh':mpmath.cosh,'Tanh':mpmath.tanh,'Asinh':mpmath.asinh,'Acosh':mpmath.acosh,'Atanh':mpmath.atanh,'Cbrt':mpmath.cbrt}
def rnd(n,lo,hi):   # a finite float with a binary exponent from lo to hi, any sign
    f,bias=(52,1023) if n==8 else (23,127)
    e=random.randint(lo,hi)+bias
    e=max(0,min(e,2*bias))
    m=random.getrandbits(f)
    if random.random()<0.25: m&=~((1<<random.randint(1,f))-1)     # few bits
    return (random.getrandbits(1)<<(8*n-1))|(e<<f)|m
def one(n):
    f,bias=(52,1023) if n==8 else (23,127)
    return bias<<f
def near(n,x,k):
    return x+random.randint(-k,k)
done=0; names=list(funcs)+['Pow','Atan2']
while done<count:
    name=random.choice(names); n=8 if random.random()<0.7 else 4
    big=1000 if n==8 else 120
    b=None
    if name in ('Sin','Cos','Tan'):
        a=rnd(n,*random.choice([(-8,8),(-30,30),(-big,big),(60,big)]))
    elif name in ('Asin','Acos','Atanh'):
        a=rnd(n,*random.choice([(-1,-1),(-10,-1),(-60,-1)]))
        if random.random()<0.2: a=(a&(1<<(8*n-1)))|(one(n)-random.randint(1,50))
    elif name in ('Log','Log2','Log10'):
        a=rnd(n,*random.choice([(-3,3),(-big,big),(0,0)]))&~(1<<(8*n-1))
        if random.random()<0.2: a=near(n,one(n),60)
        if random.random()<0.1: a=tofloat(Fraction(2)**random.randint(-100,100),n) if name=='Log2' else tofloat(Fraction(10)**random.randint(0,10),n)
    elif name=='Acosh':
        a=rnd(n,*random.choice([(0,3),(0,big)]))&~(1<<(8*n-1))
        if random.random()<0.2: a=one(n)+random.randint(1,60)
    elif name in ('Exp','Sinh','Cosh'):
        a=rnd(n,*random.choice([(-4,4),(-40,9),(5,9)]))
    elif name in ('Tanh','Asinh','Atan','Cbrt'):
        a=rnd(n,*random.choice([(-4,4),(-40,6),(-big,big)]))
        if name=='Cbrt' and random.random()<0.2: a=tofloat(Fraction(random.randint(-200,200))**3/Fraction(8)**random.randint(0,3),n)
    elif name=='Atan2':
        a=rnd(n,*random.choice([(-4,4),(-big,big)])); b=rnd(n,*random.choice([(-4,4),(-big,big)]))
    else:
        r=random.random()
        if r<0.35:
            a=rnd(n,-3,3)&~(1<<(8*n-1)); b=rnd(n,-4,6)
        elif r<0.55:   # whole powers, squares and halves: the exact ones
            a=tofloat(Fraction(random.randint(-3000,3000),random.choice([1,2,4,16,64])),n); b=tofloat(Fraction(random.randint(-12,24),random.choice([1,1,2,4])),n)
            if random.random()<0.5: a=tofloat(Fraction(random.randint(1,2**13))**2/Fraction(4)**random.randint(0,6),n)
        elif r<0.7:    # a square that lands half-way between two floats
            bits=27 if n==8 else 13
            a=tofloat(Fraction(random.getrandbits(bits)|(1<<(bits-1))|1,1<<random.randint(0,40)),n); b=tofloat(Fraction(2),n)
        elif r<0.85:
            a=near(n,one(n),1000); b=rnd(n,10,50)
        else:
            a=rnd(n,-big,big)&~(1<<(8*n-1)); b=rnd(n,-8,3)
    ka=parts(a,n)
    if ka[0]!='F' or ka[2]==0: continue
    x=ka[2]
    try:
        mp.prec=700
        if name=='Pow':
            kb=parts(b,n)
            if kb[0]!='F' or kb[2]==0: continue
            y=kb[2]
            if x<0 and y.denominator!=1: continue
            if y.denominator==1 and abs(y.numerator)<=64 and x.numerator.bit_length()*abs(y.numerator)<5000:
                fr=x**y.numerator                      # exact, as a fraction
            else:
                l=mpmath.log(mpf(abs(x.numerator))/mpf(x.denominator))*(mpf(y.numerator)/mpf(y.denominator))
                if l>800: fr=Fraction(10)**400
                elif l<-800: fr=Fraction(1,10**400)
                else: fr=frac(mpmath.exp(l))
                if x<0 and y.numerator%2==1: fr=-fr
                # a square root that is exact
                if y.denominator==2 and x>0:
                    from math import isqrt
                    sn,sd=isqrt(x.numerator),isqrt(x.denominator)
                    if sn*sn==x.numerator and sd*sd==x.denominator and abs(y.numerator)<=64: fr=Fraction(sn,sd)**y.numerator
        elif name=='Atan2':
            kb=parts(b,n)
            if kb[0]!='F' or kb[2]==0: continue
            fr=frac(mpmath.atan2(mpf(x.numerator)/mpf(x.denominator),mpf(kb[2].numerator)/mpf(kb[2].denominator)))
        else:
            if name in ('Sin','Cos','Tan'): mp.prec=700+max(0,x.numerator.bit_length()-x.denominator.bit_length())
            if name in ('Log','Log2','Log10') and x<=0: continue
            if name=='Acosh' and x<1: continue
            if name in ('Asin','Acos','Atanh') and abs(x)>=1: continue
            if name in ('Exp','Sinh','Cosh') and abs(x)>800: continue
            xv=mpf(x.numerator)/mpf(x.denominator)
            if name=='Cbrt': v=mpmath.sign(xv)*mpmath.cbrt(abs(xv))
            else: v=funcs[name](xv)
            fr=frac(mpmath.re(v))
    except Exception as ex:
        sys.stderr.write("skipped %s %x: %s\n"%(name,a,ex)); continue
    r=tofloat(fr,n)
    w=2*n
    print("%s|%d|%0*X|%s|%0*X"%(name,n,w,a,("%0*X"%(w,b)) if b is not None else "-",w,r))
    done+=1
