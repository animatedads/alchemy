#import <Foundation/Foundation.h>
int main(void) {
  @autoreleasepool {
    NSString *p[] = {@"^", @"$", @"\\b", @"^.*$", @"\\A.", @".\\z", @".\\Z", @"(?<=b)c|b(?=c)", @"(?<!a)b|c(?!\\n)", @"[^x]c"};
    NSString *s[] = {@"abc\nbc\n", @"\r\nab\rc\n\n", @"bc bc", @"\nabc"};
    int ro[] = {0, 24, 48}, mo[] = {0, 4, 16, 24};
    for (int i = 0; i < 10; i++) for (int a = 0; a < 3; a++) { printf("%d.%d:", i, ro[a]); NSRegularExpression *r = [NSRegularExpression regularExpressionWithPattern:p[i] options:ro[a] error:NULL];
      for (int j = 0; j < 4; j++) for (int b = 0; b < 4; b++) for (int g = 0; g < 2; g++) { NSUInteger l = s[j].length; NSRange w = g ? NSMakeRange(1, l - 2) : NSMakeRange(0, l); printf(" "); [r enumerateMatchesInString:s[j] options:mo[b] range:w usingBlock:^(NSTextCheckingResult *m, NSMatchingFlags f, BOOL *stop) { printf("%lu%lu,", (unsigned long)m.range.location, (unsigned long)m.range.length); }]; } printf("\n"); }
  }
  return 0;
}
