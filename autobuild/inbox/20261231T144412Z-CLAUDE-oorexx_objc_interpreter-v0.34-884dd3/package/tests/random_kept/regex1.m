#import <Foundation/Foundation.h>
int main(void) { @autoreleasepool {
 NSArray *p = @[@".{2}?[[:digit:]b]*?a",
  @"\\P{L}*+{[[:^alpha:]]\\z",
  @"(?=\\Qa.\\E[^a]|(?<=[ab]\\w)[a-c1]{1,2}?)c",
  @"^^|\\1++",
  @"\\Z(?<n>(?i:[\\d-])a{0,}+[[:digit:]b]|[a-c1]\\Qa.\\E{1,2}+)",
  @"[^a]",
  @".*?[",
  @"(?<n>[ab]{1,2}\\B)b??",
  @"(?i:b{2}(?i)[[:^alpha:]])",
  @"b{1,2}|(?!\\p{L}*)[ab]",
  @"c\\A(?<n>([[:^alpha:]]$\\z){1,2}?(?=\\x61$-))",
  @"\\d++"];
 NSArray *t = @[@"A-.cAAAacb- ", @"-.", @"aAa1a1bbAa--", @"1a-.b-acAc-.", @" "];
 for (NSString *s in p) {
  NSError *e = nil; NSRegularExpression *x = [NSRegularExpression regularExpressionWithPattern:s options:NSRegularExpressionCaseInsensitive error:&e];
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
