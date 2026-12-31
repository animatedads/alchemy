#import <Foundation/Foundation.h>
static void r(NSRange x) { if (x.location == NSNotFound) printf("- "); else printf("%lu+%lu ", (unsigned long)x.location, (unsigned long)x.length); }
int main(void) {
  @autoreleasepool {
    NSArray *t = @[@"abc", @"ABC", @"\u00e4bc", @"a\u0308bc", @"file9", @"file10", @"", @"abcabc", @"xABCy"]; NSUInteger o[] = {0, 1, 2, 4, 5, 8, 9, 12, 13, 64, 65, 128, 129, 256, 512, 513, 385};
    for (int k = 9; k < 17; k++) { printf("compare %lu: ", (unsigned long)o[k]); for (NSString *a in t) for (NSString *b in t) printf("%d", (int)[a compare:b options:o[k]] + 1); printf("\n"); }
    NSString *s = @"xabcABC\u00e4bca\u0308bcabc"; NSArray *f = @[@"abc", @"ABC", @"x", @"\u00e4", @"a\u0308bc", @"c", @"zz", @"xa", @"bc"];
    for (int k = 0; k < 17; k++) { if ((o[k] & 64) || (o[k] < 14 && (o[k] & 7) < 4)) continue; printf("range %lu: ", (unsigned long)o[k]); for (NSString *x in f) { r([s rangeOfString:x options:o[k]]); r([s rangeOfString:x options:o[k] range:NSMakeRange(1, s.length - 2)]); } printf("\n"); }
    for (int k = 0; k < 17; k++) { if ((o[k] & 64) || (o[k] < 14 && o[k] > 7)) continue; printf("replace %lu: ", (unsigned long)o[k]); for (NSString *x in f) printf("%s ", [s stringByReplacingOccurrencesOfString:x withString:@"_" options:o[k] range:NSMakeRange(0, s.length)].UTF8String); printf("\n"); }
  }
  return 0;
}
