# gen.py -- random Objective-C programs: gen.py KIND SEED (arith | arc | mrc | coll)
# Architecture: Tom Dyer. Code: Claude (Opus 5.6). Test tool only; the interpreter is ooRexx.
import random, sys
kind, seed = sys.argv[1], int(sys.argv[2]); R = random.Random(seed * 7919 + hash(kind) * 0 + len(kind)); out = []
def w(s): out.append(s)
w('#import <Foundation/Foundation.h>')
if kind == 'arith':
    T = ['int', 'unsigned', 'long', 'unsigned long', 'short', 'unsigned char', 'double', 'char', 'float', 'NSInteger', 'NSUInteger']
    F = {'int': '%d', 'unsigned': '%u', 'long': '%ld', 'unsigned long': '%lu', 'short': '%d', 'unsigned char': '%d', 'double': '%.15g', 'char': '%d', 'float': '%.7g', 'BOOL': '%d', 'NSInteger': '%ld', 'NSUInteger': '%lu'}
    V = []
    def isint(e): return True
    def ex(d, whole=False):
        vs = [v for v in V if not (whole and v[1] in ('double', 'float'))]
        if d == 0 or R.random() < .2:
            if vs and R.random() < .7: return R.choice(vs)[0]
            if whole or R.random() < .7: return R.choice(['0', '1', '2', '7', '13', '100', '255', '3u', '40L', '5UL', "'a'", '1000'])
            return R.choice(['0.5', '1.25', '3.0', '0.1', '2.7f', '1e3'])
        c = R.random(); a = lambda: ex(d - 1, whole)
        if c < .45: return '(%s %s %s)' % (a(), R.choice('+-*'), a())
        if c < .55: return '(%s %s ((%s) | 1))' % (ex(d - 1, True), R.choice('/%'), ex(d - 1, True))
        if c < .65: return '(%s %s %s)' % (ex(d - 1, True), R.choice('&|^'), ex(d - 1, True))
        if c < .75: return '(%s %s %s)' % (a(), R.choice(['<', '>', '==', '!=', '<=', '>=']), a())
        if c < .8: return '(%s %s %s)' % (a(), R.choice(['&&', '||']), a())
        if c < .86: return '(%s ? %s : %s)' % (a(), a(), a())
        if c < .9: return '(%s%s)' % (R.choice(['-', '!']), a())
        if c < .93: return '(~%s)' % ex(d - 1, True)
        if c < .96: return '((%s)%s)' % (R.choice(['int', 'unsigned', 'short', 'unsigned char', 'long']), ex(d - 1, True))
        return '(%s %s (%s & 7))' % (ex(d - 1, True), R.choice(['<<', '>>']), ex(d - 1, True))
    w('int main() {')
    for i in range(6):
        t = R.choice(T); e = ex(2, t not in ('double', 'float')); w(f'  {t} v{i} = {e};'); V.append((f'v{i}', t)); w(f'  printf("{F[t]}\\n", v{i});')
    for k in range(8):
        v, t = R.choice(V); c = R.random(); wh = t not in ('double', 'float')
        if c < .3: w(f'  {v} = {ex(3, wh)};')
        elif c < .5: w(f'  {v} {R.choice(["+=", "-=", "*="])} {ex(2, wh)};')
        elif c < .6 and t != 'BOOL': w(f'  {v}{R.choice(["++", "--"])};')
        elif c < .8: w(f'  if ({ex(2)}) {v} = {ex(2, wh)}; else {v} = {ex(1, wh)};')
        else: w(f'  for (int i = 0; i < {R.randint(1, 5)}; i++) {{ {v} += {R.choice(["i", "1", "2"])}; if ({ex(1)}) break; }}')
        w(f'  printf("{F[t]}\\n", {v});')
    w('  return 0;\n}')
elif kind in ('arc', 'mrc'):
    arc = kind == 'arc'
    w('@interface N : NSObject {\n  int num; N *held; NSMutableArray *bag;\n}\n- (id)initNum:(int)n;\n- (int)num;\n- (N *)held;\n- (void)setHeld:(N *)h;\n- (void)put:(N *)x;\n- (void)clear;\n@end')
    if arc: w('''@implementation N
- (id)initNum:(int)n { self = [super init]; num = n; bag = [[NSMutableArray alloc] init]; return self; }
- (int)num { return num; }
- (N *)held { return held; }
- (void)setHeld:(N *)h { held = h; }
- (void)put:(N *)x { [bag addObject:x]; }
- (void)clear { [bag removeAllObjects]; }
- (void)dealloc { printf("-%d ", num); }
@end''')
    else: w('''@implementation N
- (id)initNum:(int)n { self = [super init]; num = n; bag = [[NSMutableArray alloc] init]; return self; }
- (int)num { return num; }
- (N *)held { return held; }
- (void)setHeld:(N *)h { if (h != held) { [held release]; held = [h retain]; } }
- (void)put:(N *)x { [bag addObject:x]; }
- (void)clear { [bag removeAllObjects]; }
- (void)dealloc { printf("-%d ", num); [held release]; [bag release]; [super dealloc]; }
@end''')
    n = [0]
    def new(): n[0] += 1; return f'[[N alloc] initNum:{n[0]}]'
    w('int main() {\n  @autoreleasepool {')
    V = []; W = []; B = []; hi = {}   # hi: only younger-to-older links, so no cycles
    ident = [0]
    def body(depth, pad):
        mine = []
        for _ in range(R.randint(5, 9)):
            c = R.random(); p = '  ' * pad
            if c < .25 or not V:
                ident[0] += 1; v = f'v{ident[0]}'; w(f'{p}N *{v} = {new()};'); V.append(v); mine.append(v)
            elif c < .35 and arc: w(f'{p}{R.choice(V)} = {R.choice(V + ["nil", new()])};')
            elif c < .35: v = R.choice(V); w(f'{p}[{v} release]; {v} = {new()};')
            elif c < .47: a = R.randrange(len(V)); b = R.randrange(len(V)); w(f'{p}if ([{V[a]} num] > [{V[b]} num]) [{V[a]} setHeld:{V[b]}];')
            elif c < .55: a = R.randrange(len(V)); b = R.randrange(len(V)); w(f'{p}if ({V[b]} != nil && [{V[a]} num] > [{V[b]} num]) [{V[a]} put:{V[b]}];')
            elif c < .6: w(f'{p}[{R.choice(V)} clear];')
            elif c < .68: w(f'{p}[{R.choice(V)} setHeld:nil];')
            elif c < .76: v = R.choice(V); w(f'{p}printf("%d/%d ", [{v} num], [[{v} held] num]);')
            elif c < .82 and arc:
                ident[0] += 1; k = f'w{ident[0]}'; w(f'{p}__weak N *{k} = {R.choice(V)};'); W.append(k); mine.append(k)
            elif c < .88 and W: w(f'{p}printf("w%d ", {R.choice(W)} == nil);')
            elif c < .94 and arc:
                ident[0] += 1; k = f'b{ident[0]}'; v = R.choice(V); w(f'{p}int (^{k})(void) = ^{{ return [{v} num]; }};'); w(f'{p}printf("b%d ", {k}());'); 
            elif depth < 2:
                w(f'{p}{{' if arc or R.random() < .5 else f'{p}@autoreleasepool {{'); body(depth + 1, pad + 1); w(p + '}'); w(f'{p}printf("| ");')
            elif not arc: v = R.choice(V); w(f'{p}[[{v} retain] autorelease];')
        for m in reversed(mine):
            if m in V:
                V.remove(m)
                if not arc: w('  ' * pad + f'[{m} release];')
            else: W.remove(m)
    body(0, 2)
    w('  }\n  printf("end\\n"); return 0;\n}')
else:
    w('static NSComparisonResult by(id a, id b) { return [a compare:b]; }\nint main() {\n  @autoreleasepool {')
    S = ['@"%s"' % x for x in ('kiwi', 'fig', 'Apple', 'pear 7', '12', '', 'zz top', 'a,b,c')]
    w('    NSMutableArray *a = [NSMutableArray array]; NSMutableDictionary *d = [NSMutableDictionary dictionary]; NSMutableString *s = [NSMutableString string]; NSMutableSet *t = [NSMutableSet set]; NSString *p = @"";')
    def val(): return R.choice(S + ['p', '[p uppercaseString]', f'[NSString stringWithFormat:@"%d-%@", {R.randint(-50, 50)}, p]', '[[s copy] description]', '[[s copy] lowercaseString]'])
    for _ in range(30):
        i = R.randint(0, 9); v = val()
        w('    @try { ' + R.choice([
            f'[a addObject:{v}];', f'[a addObject:{v}];', f'[a insertObject:{v} atIndex:{i % 4}];', f'[a removeObjectAtIndex:{i % 5}];', f'[a removeObject:{v}];', f'a[{i % 5}] = {v};',
            f'd[{v}] = @({i});', f'd[{v}] = {val()};', f'[d removeObjectForKey:{v}];', f'[t addObject:{v}];', f'[t removeObject:{v}];',
            f'if ([s length] < 60) [s appendString:{v}];', f'[s insertString:{v} atIndex:{i}];', f'[s deleteCharactersInRange:NSMakeRange({i % 4}, {R.randint(0, 5)})];', f'if ([s length] < 60) [s appendFormat:@"%0{i % 5 + 1}d|%.{i % 4}f", {R.randint(-99, 99)}, {R.choice([0.5, 2.25, 1.0, 0.125, 9.99])}];',
            f'p = [s substringToIndex:{i}];', f'p = [{v} substringFromIndex:{i % 3}];', f'p = [a componentsJoinedByString:@","]; if ([p length] > 30) p = [p substringToIndex:20];', f'p = [[{v} componentsSeparatedByString:@"{R.choice([",", " ", "a", "--"])}"] lastObject];', f'p = [{v} stringByReplacingOccurrencesOfString:@"{R.choice(["a", "p", "1"])}" withString:@"{R.choice(["", "XY"])}"];',
            '[a sortUsingSelector:@selector(compare:)];', '[a exchangeObjectAtIndex:0 withObjectAtIndex:%d];' % (i % 4),
        ]) + ' } @catch (NSException *e) { printf("! %s\\n", [[e name] UTF8String]); }')
        w('    ' + R.choice([
            'printf("%s\\n", [[a componentsJoinedByString:@"/"] UTF8String]);', 'printf("%s\\n", [p UTF8String]);', 'printf("%s\\n", [s UTF8String]);',
            'for (id k in [[d allKeys] sortedArrayUsingSelector:@selector(compare:)]) printf("%s=%s ", [k UTF8String], [[d[k] description] UTF8String]); printf("\\n");',
            f'printf("%lu %d %d\\n", (unsigned long)[t count], [t containsObject:{val()}], [a containsObject:{val()}]);',
            f'printf("%d %d %d\\n", (int)[a indexOfObject:{v}], [p intValue], (int)[p compare:{val()}]);',
            f'{{ NSRange r = [s rangeOfString:{R.choice(S[:5] + S[6:])}]; if (r.location == NSNotFound) printf("none\\n"); else printf("%lu+%lu\\n", (unsigned long)r.location, (unsigned long)r.length); }}',
            f'printf("%.3f %d %d\\n", [{v} doubleValue], [p hasPrefix:@"a"], [p hasSuffix:{R.choice(S[:5] + S[6:])}]);']))
    w('  }\n  return 0;\n}')
print('\n'.join(out))
