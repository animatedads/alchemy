#!/usr/bin/env python3
"""gen_regex.py SEED -- a random Objective-C program that asks NSRegularExpression.
   Architecture: Tom Dyer (Rexxmas).  Code: Claude (Opus 5.6), 2026-12-26."""
import random, sys
r = random.Random(int(sys.argv[1]))
ATOM = ['a','b','c','1','.','\\d','\\w','\\s','\\W','\\D','[ab]','[^a]','[a-c1]','[[:digit:]b]','[\\d-]','[^\\w]','[a-z&&[^b]]','\\b','\\B','\\p{L}','\\P{L}','\\x61','-','^','$','\\.','\\Qa.\\E','[[:^alpha:]]','(?i)','\\A','\\Z','\\z','\\1','\\k<n>']
def piece(d):
    x = r.random()
    if d and x < .28:
        g = r.choice(['(','(','(?:','(?=','(?!','(?<=','(?<!','(?>','(?i:','(?<n>','(?-i:'])
        look = g in ('(?<=','(?<!')
        s = g + (''.join(r.choice(['a','b','1','\\d','[ab]','.','\\w']) for _ in range(r.randint(1,2))) if look else alt(d-1)) + ')'
        if look: return s
    else: s = r.choice(ATOM)
    if s in ('^','$','(?i)','\\b','\\B','\\A','\\Z','\\z') or s.startswith(('(?=','(?!')): return s
    if r.random() < .4: s += r.choice(['*','+','?','{2}','{1,2}','{0,}']) + r.choice(['','','','?','+'])
    if r.random() < .015: s += r.choice(['(',')','[','{','\\','*'])
    return s
def alt(d): return '|'.join(''.join(piece(d) for _ in range(r.randint(1,3))) for _ in range(r.choice([1,1,1,2])))
def c(s): return '@"' + s.replace('\\','\\\\').replace('"','\\"').replace('\n','\\n') + '"'
P = [alt(2) for _ in range(12)]
T = [''.join(r.choice('aabbcA1 .-\n') for _ in range(r.randint(0,12))) for _ in range(5)]
print('#import <Foundation/Foundation.h>\nint main(void) { @autoreleasepool {\n NSArray *p = @[' + ',\n  '.join(map(c,P)) + '];\n NSArray *t = @[' + ', '.join(map(c,T)) + '];')
print(''' for (NSString *s in p) {
  NSError *e = nil; NSRegularExpression *x = [NSRegularExpression regularExpressionWithPattern:s options:%s error:&e];
  if (!x) { printf("%%s: wrong, %%d %%ld\\n", s.UTF8String, e != nil, (long)e.code); continue; }
  printf("%%s: %%lu groups\\n", s.UTF8String, (unsigned long)x.numberOfCaptureGroups);
  for (NSString *u in t) {
   for (NSTextCheckingResult *m in [x matchesInString:u options:0 range:NSMakeRange(0, u.length)]) {
    printf(" "); for (NSUInteger i = 0; i < m.numberOfRanges; i++) { NSRange g = [m rangeAtIndex:i]; if (g.location == NSNotFound) printf("(-)"); else printf("(%%lu %%lu)", (unsigned long)g.location, (unsigned long)g.length); }
   }
   printf(" [%%s]\\n", [x stringByReplacingMatchesInString:u options:0 range:NSMakeRange(0, u.length) withTemplate:@"<$0>"].UTF8String);
  }
 }
} return 0; }''' % r.choice(['0','0','NSRegularExpressionCaseInsensitive','NSRegularExpressionAnchorsMatchLines','NSRegularExpressionDotMatchesLineSeparators','NSRegularExpressionIgnoreMetacharacters']))
