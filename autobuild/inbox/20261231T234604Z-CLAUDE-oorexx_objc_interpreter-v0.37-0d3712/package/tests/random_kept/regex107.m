#import <Foundation/Foundation.h>
int main(void) { @autoreleasepool {
 NSArray *p = @[@"[[:^alpha:]](?i:c\\P{L}{1,2}).",
  @"\\d{2}?",
  @"\\.",
  @"\\p{L}++(?i)",
  @"[[:digit:]b]\\1\\c",
  @"\\x61{\\B(?<!.[ab])",
  @"\\Qa.\\E{0,}?[[:^alpha:]]",
  @"a",
  @"b",
  @"\\B",
  @"(?:(?-i:\\s{1,2})a-{0,}{|(?:.))",
  @"^[[:digit:]b]{2}?\\w|\\b[[:digit:]b]\\A"];
 NSArray *t = @[@"ca 1", @"bbb1bAaa", @"A bcAA1c.1-", @"ab1  1", @"1A-bbcca"];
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
