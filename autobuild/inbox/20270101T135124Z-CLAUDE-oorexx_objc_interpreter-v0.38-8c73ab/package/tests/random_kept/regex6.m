#import <Foundation/Foundation.h>
int main(void) { @autoreleasepool {
 NSArray *p = @[@"c{0,}+^",
  @"(?=\\w{1,2}\\d(?<!\\d.)|\\B)",
  @"[a-c1]",
  @"\\1|(?<!1[ab])(?i:\\b)+?",
  @"(?i:b)\\k<n>+?\\.{2}",
  @"(?i)$\\k<n>",
  @"(?-i:[^a]{1,2}[a-c1]{2}){2}?|\\Z$",
  @"\\A[ab]|\\b\\.",
  @"(?i)[^a]{1,2}",
  @"\\z1",
  @"(?i:\\w+|(?-i:\\Z.\\d{0,}))(?=(?i)\\Z|\\B\\Bc?)(?i)",
  @"[^\\w]"];
 NSArray *t = @[@"abAAaab1", @"ab\na1", @"b  \nabaA", @"ab.bbcb.", @"1bb-b1bAb"];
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
