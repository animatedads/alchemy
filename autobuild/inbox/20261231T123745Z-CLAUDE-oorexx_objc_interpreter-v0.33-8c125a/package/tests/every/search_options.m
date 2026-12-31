#import <Foundation/Foundation.h>
static void r(NSRange x) { if (x.location == NSNotFound) printf("- "); else printf("%lu+%lu ", (unsigned long)x.location, (unsigned long)x.length); }
int main(void) {
  @autoreleasepool {
    NSArray *t = @[@"abc", @"ABC", @"\u00e4bc", @"a\u0308bc", @"file9", @"file10", @"", @"abcabc", @"xABCy"]; NSUInteger o[] = {0, 1, 2, 4, 5, 8, 9, 12, 13, 64, 65, 128, 129, 256, 512, 513, 385};
    for (int k = 0; k < 17; k++) { if (o[k] > 13 && o[k] != 256) continue; printf("compare %lu: ", (unsigned long)o[k]); for (NSString *a in t) for (NSString *b in t) printf("%d", (int)[a compare:b options:o[k]] + 1); printf("\n"); }
    NSString *s = @"xabcABC\u00e4bca\u0308bcabc"; NSArray *f = @[@"abc", @"ABC", @"x", @"\u00e4", @"a\u0308bc", @"c", @"zz", @"xa", @"bc"];
    for (int k = 0; k < 17; k++) { if ((o[k] > 13 && o[k] != 256 && o[k] != 512) || o[k] == 4 || o[k] == 5) continue; printf("range %lu: ", (unsigned long)o[k]); for (NSString *x in f) { r([s rangeOfString:x options:o[k]]); r([s rangeOfString:x options:o[k] range:NSMakeRange(1, s.length - 2)]); } printf("\n"); }
    for (int k = 0; k < 17; k++) { if (o[k] > 13 || o[k] < 2 || o[k] == 4 || o[k] == 5) continue; printf("replace %lu: ", (unsigned long)o[k]); for (NSString *x in f) printf("%s ", [s stringByReplacingOccurrencesOfString:x withString:@"_" options:o[k] range:NSMakeRange(0, s.length)].UTF8String); printf("\n"); }
    NSString *g = @"a1b22-c333"; for (NSString *p in @[@"[0-9]+", @"^A", @"B", @"\\d$"]) for (int k = 1024; k < 1024 + 16; k++) { if (k & 6) continue; printf("%d %s ", k, p.UTF8String); r([g rangeOfString:p options:k]); printf("%s ", [g stringByReplacingOccurrencesOfString:p withString:@"<#>" options:k range:NSMakeRange(0, g.length)].UTF8String); } printf("\n");
    NSCharacterSet *c = [NSCharacterSet decimalDigitCharacterSet]; for (int k = 0; k < 16; k++) { if (k & 2) continue; r([g rangeOfCharacterFromSet:c options:k]); r([g rangeOfCharacterFromSet:c options:k range:NSMakeRange(1, 5)]); } printf("\n");
  }
  return 0;
}
