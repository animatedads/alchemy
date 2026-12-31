#import <Foundation/Foundation.h>
int main(void) { @autoreleasepool {
 NSArray *p = @[@"\\B",
  @"[^a]{0,}?",
  @"(?<!\\d1)\\.(?>\\z\\P{L}(?<!b\\w))",
  @"[a-z&&[^b]]",
  @"(?i)\\d[^a]+|$[ab]((?<=\\w)|[^a])",
  @"(?!(\\Qa.\\E?\\W{2}\\s{0,}|[ab]{0,}-?){2}+\\.)-",
  @"\\k<n>*",
  @"(?i:[[:^alpha:]]{2}+)*+\\Qa.\\E",
  @"(?<!\\d1)\\da",
  @"\\W[a-c1]\\d*",
  @"(?<=\\w1)",
  @"a{2}?(?i)|1(?>\\x61(?i:\\x61$)\\w|^^.{0,}+)(?![\\d-]{0,}(?:\\s\\1)*a)"];
 NSArray *t = @[@"1Ac\naaca1 cb", @"a-cbab.", @"a-ba \n1--", @"cAAaA", @"ba-.baabAaaa"];
 for (NSString *s in p) {
  NSError *e = nil; NSRegularExpression *x = [NSRegularExpression regularExpressionWithPattern:s options:NSRegularExpressionDotMatchesLineSeparators error:&e];
  if (!x) { printf("%s: wrong, %d %ld\n", s.UTF8String, e != nil, (long)e.code); continue; }
  printf("%s: %lu groups\n", s.UTF8String, (unsigned long)x.numberOfCaptureGroups);
  for (NSString *u in t) {
   for (NSTextCheckingResult *m in [x matchesInString:u options:0 range:NSMakeRange(0, u.length)]) {
    printf(" "); for (NSUInteger i = 0; i < m.numberOfRanges; i++) { NSRange g = [m rangeAtIndex:i]; if (g.location == NSNotFound) printf("(-)"); else printf("(%lu %lu)", (unsigned long)g.location, (unsigned long)g.length); }
   }
   printf(" [%s]\n", [x stringByReplacingMatchesInString:u options:0 range:NSMakeRange(0, u.length) withTemplate:@"<$0>"].UTF8String);
  }
 }
} return 0; }
