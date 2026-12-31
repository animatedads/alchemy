#import <Foundation/Foundation.h>
int main(void) {
  @autoreleasepool {
    NSString *t = @"Hello wor1d.\nThe s\u00e9cond line? Yes, it's.\n\nLast"; NSString *n[] = {@"lines", @"paras", @"chars", @"words", @"sents"};
    for (int u = 0; u < 5; u++) for (int k = 0; k < 4; k++) { NSUInteger o = u | (k & 1 ? 256 : 0) | (k & 2 ? 512 : 0); if (u == 2 && k) continue; printf("%s %d:", n[u].UTF8String, k); [t enumerateSubstringsInRange:NSMakeRange(1, t.length - 3) options:o usingBlock:^(NSString *s, NSRange r, NSRange e, BOOL *stop) { printf(" %s[%lu+%lu,%lu+%lu]", s ? [s stringByReplacingOccurrencesOfString:@"\n" withString:@"/"].UTF8String : "nil", (unsigned long)r.location, (unsigned long)r.length, (unsigned long)e.location, (unsigned long)e.length); }]; printf("\n"); }
    NSString *x = [@"e\u0301\uac00" decomposedStringWithCanonicalMapping]; printf("%lu %lu %d\n", (unsigned long)x.length, (unsigned long)[x precomposedStringWithCanonicalMapping].length, [@"e\u0301\uac00" isEqualToString:x]);
  }
  return 0;
}
