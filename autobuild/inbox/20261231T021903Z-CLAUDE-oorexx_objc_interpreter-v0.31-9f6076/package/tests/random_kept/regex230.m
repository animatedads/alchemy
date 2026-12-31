#import <Foundation/Foundation.h>
int main(void) { @autoreleasepool {
 NSArray *p = @[@"b\\Z",
  @"[a-z&&[^b]]*[a-c1]{0,}(?-i:(?i)c*\\p{L}|\\Qa.\\E\\P{L}?)|(?:\\w{2})",
  @"\\B^",
  @"\\P{L}\\z(?:(?-i:\\s))",
  @"\\z",
  @"(?<!a\\d)|\\w*?",
  @"(?!(?<n>\\w))\\D\\k<n>{0,}|\\A(?<!a\\d)",
  @"\\k<n>*?\\.\\A",
  @"^^|[[:^alpha:]]*",
  @"[^a]{1,2}[ab]",
  @"[[:^alpha:]]{2}+",
  @"\\x61"];
 NSArray *t = @[@".c\n\na \na", @"a", @"bac.", @".", @".c"];
 for (NSString *s in p) {
  NSError *e = nil; NSRegularExpression *x = [NSRegularExpression regularExpressionWithPattern:s options:0 error:&e];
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
