# gen_library.py KIND SEED -- many random calls of the library in one program:
# regex, scan, number, date, sort. Architecture: Tom Dyer. Code: Claude (Opus 5.6), 2026-12-24.
import random, sys
kind, seed = sys.argv[1], int(sys.argv[2]); R = random.Random(kind + str(seed)); pick = R.choice
def q(s): return '"' + ''.join('\\' + c if c in '"\\' else ('\\n' if c == '\n' else ('\\t' if c == '\t' else c)) for c in s).replace('??', '?\\?') + '"'
out = ['#import <Foundation/Foundation.h>']
def regex(d):
    if d == 0: return pick(['a', 'b', 'c', '.', '[ab]', '[^a]', '\\\\d'.replace('\\\\', '\\'), '\\w', '1', '\\s', '[a-c1]', '-'])
    k = R.randrange(9)
    if k < 3: return regex(d - 1) + regex(d - 1)
    if k == 3: return '(' + regex(d - 1) + '|' + regex(d - 1) + ')'
    if k == 4: return '(' + regex(d - 1) + ')' + pick(['*', '+', '?', '{2}', '{1,2}'])
    if k == 5: return regex(0) + pick(['*', '+', '?', '*?', '+?', '??', '{2,}', '{0,2}?'])
    if k == 6: return '(?:' + regex(d - 1) + ')' + pick(['', '+', '?'])
    if k == 7: return pick(['^', '\\b', '(?=' + regex(0) + ')', '(?!' + regex(0) + ')']) + regex(d - 1)
    return regex(d - 1) + pick(['$', '\\b', '', ''])
if kind == 'regex':
    out.append('static void t(NSString *p, NSString *s, NSUInteger o) { NSRegularExpression *r = [NSRegularExpression regularExpressionWithPattern:p options:o error:nil]; if (!r) { printf("bad\\n"); return; } for (NSTextCheckingResult *m in [r matchesInString:s options:0 range:NSMakeRange(0, s.length)]) { for (NSUInteger i = 0; i < m.numberOfRanges; i++) { NSRange g = [m rangeAtIndex:i]; if (g.location == NSNotFound) printf("- "); else printf("%lu,%lu ", (unsigned long)g.location, (unsigned long)g.length); } printf("; "); } printf("[%s]\\n", [[r stringByReplacingMatchesInString:s options:0 range:NSMakeRange(0, s.length) withTemplate:@"<$0>"] UTF8String]); }')
    out.append('int main() { @autoreleasepool {')
    for i in range(60): out.append('t(@%s, @%s, %d);' % (q(regex(R.randrange(1, 4))), q(''.join(pick('aabbc1 -Ab') for _ in range(R.randrange(0, 11)))), pick([0, 0, 1])))
elif kind == 'scan':
    out.append('int main() { @autoreleasepool { int n; int a, b; unsigned x; float f; double d; long l; char c, w[40], v[40]; char *e;')
    def num(): return pick(['', ' ', '  ']) + pick(['', '-', '+', '--']) + pick(['0', '7', '42', '0x1F', '017', '99999', '3.5', '.5', '5.', '1e3', '0x1.8p3', '0x', '1.5e-2x', 'abc', ''])
    for i in range(60):
        s = ''.join(pick([num, num, lambda: pick(['abc', ' word', ',', ':', ' ', 'x1'])])() for _ in range(R.randrange(1, 4)))
        k = R.randrange(9)
        if k == 2: s = s.replace('0x', '0')                 # glibc's scanf fails where Apple's puts back
        if k == 0: out.append('a=b=-9; n=sscanf(%s,"%s",&a,&b); printf("%%d %%d %%d\\n",n,a,b);' % (q(s), pick(['%d%d', '%d,%d', '%i %i', '%2d%d', '%d:%d', '%*d%d %d'])))
        elif k == 1: out.append('a=-9; strcpy(w,"-"); n=sscanf(%s,"%s",w,&a); printf("%%d %%s %%d\\n",n,w,a);' % (q(s), pick(['%39s%d', '%3s %d', '%39[a-z]%d', '%39[^,],%d'])))
        elif k == 2: out.append('d=-9; c=\'-\'; n=sscanf(%s,"%%lf%%c",&d,&c); printf("%%d %%g %%c\\n",n,d,c);' % q(s))
        elif k == 3: out.append('x=9; n=sscanf(%s,"%%x",&x); printf("%%d %%u\\n",n,x);' % q(s))
        elif k == 4: out.append('strcpy(v,%s); l=strtol(v,&e,%d); printf("%%ld %%s\\n",l,e);' % (q(s), pick([10, 16, 0, 8, 2, 36])))
        elif k == 5: out.append('strcpy(v,%s); d=strtod(v,&e); printf("%%g %%s\\n",d,e);' % q(s))
        elif k == 6: out.append('printf("%%d %%g %%ld\\n",atoi(%s),atof(%s),atol(%s));' % (q(s), q(s), q(s)))
        elif k == 7: out.append('printf("%%d %%.3f %%lld %%d\\n",[@%s intValue],[@%s doubleValue],[@%s longLongValue],[@%s boolValue]);' % ((q(s),) * 4))
        else: out.append('strcpy(v,%s); for (char *t=strtok(v,%s);t;t=strtok(NULL,%s)) printf("<%%s>",t); printf(" %%zu %%zu\\n",strspn(%s," +-0123"),strcspn(%s,",x"));' % (q(s), q(pick([',', ' ', ' ,', ':x'])), q(pick([',', ' ', ' ,', ':x'])), q(s), q(s)))
elif kind == 'date':
    out.append('int main() { @autoreleasepool { NSCalendar *c = [[NSCalendar alloc] initWithCalendarIdentifier:NSCalendarIdentifierGregorian]; c.timeZone = [NSTimeZone timeZoneForSecondsFromGMT:0]; NSDateFormatter *f = [NSDateFormatter new]; f.timeZone = c.timeZone; f.locale = [[NSLocale alloc] initWithLocaleIdentifier:@"en_US_POSIX"]; NSDateComponents *k, *g; NSDate *a, *b;')
    for i in range(40):
        t = R.randrange(-2 * 10**9, 5 * 10**9); f = pick(['yyyy-MM-dd HH:mm:ss', 'EEE d MMM yy', 'EEEE, MMMM dd yyyy', 'h:mm a', 'yyyyMMdd', "HH'h'mm", 'M/d/yyyy'])
        out.append('a = [NSDate dateWithTimeIntervalSince1970:%d]; f.dateFormat = @%s; printf("%%s\\n", [f stringFromDate:a].UTF8String); g = [NSDateComponents new]; g.month = %d; g.day = %d; g.year = %d; b = [c dateByAddingComponents:g toDate:a options:0]; printf("%%.0f\\n", [b timeIntervalSince1970]);' % (t, q(f), R.randrange(-30, 30), R.randrange(-40, 40), pick([0, 0, 1, -3, 4])))
        out.append('k = [c components:%s fromDate:a toDate:[a dateByAddingTimeInterval:%d] options:0]; printf("%%ld %%ld %%ld\\n", (long)k.day, (long)k.hour, (long)k.minute);' % ('NSCalendarUnitDay | NSCalendarUnitHour | NSCalendarUnitMinute', R.randrange(0, 10**8)))
elif kind == 'maths':
    out.append('int main() { @autoreleasepool {')
    for i in range(40):
        a = R.choice([R.uniform(-5, 5), R.uniform(0, 1), R.uniform(-1000, 1000), R.uniform(0, 1e-6)]); b = R.uniform(-3, 3); s = repr(a)
        out.append('printf("%%.13g %%.13g %%.13g %%.13g %%.13g %%.13g %%.13g\\n", sin(%s), cos(%s), atan(%s), exp(%s / 200), log(fabs(%s)), pow(fabs(%s), %r), atan2(%s, %r));' % (s, s, s, s, s, s, b, s, b))
        out.append('printf("%%.13g %%.13g %%g %%g %%g %%ld\\n", hypot(%s, %r), cbrt(%s), fmod(%s, 0.75), round(%s), rint(%s), lround(%s));' % (s, b, s, s, s, s, s))
out.append('} return 0; }'); print('\n'.join(out))
