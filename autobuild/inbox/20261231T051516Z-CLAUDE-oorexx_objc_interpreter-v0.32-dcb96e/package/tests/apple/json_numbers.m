#import <Foundation/Foundation.h>
int main(void) { @autoreleasepool {
  NSString *t[] = {@"[9223372036854775807]", @"[9223372036854775808]", @"[18446744073709551615]", @"[18446744073709551616]", @"[-9223372036854775808]", @"[1e3]", @"[1.0]", @"[-0]", @"[1E+2]", @"[0.1]", @"[12345678901234567890123]", @"[1e400]", @"[\"\\ud83d\\ude00\"]", @"[\"\\ud83d\"]", @"[\"a\\/b\"]", @"[\"\t\"]", @"[1,]", @"[tru]", @"{\"a\":1,\"a\":2}", @" [ ] ", @"[1 2]", @"[\"\\x\"]", @"[-]", @"[1.]", @"[nul]", @"{\"a\"}", @"{1:2}", @"[01]"};
  for (int i = 0; i < 28; i++) { NSError *e = nil; id x = [NSJSONSerialization JSONObjectWithData:[t[i] dataUsingEncoding:4] options:0 error:&e]; id y = [x isKindOfClass:[NSArray class]] ? [x firstObject] : x[@"a"]; printf("%d %s", i, x ? "ok" : "nil"); if ([y isKindOfClass:[NSNumber class]]) printf(" %s %s", [y stringValue].UTF8String, [y objCType]); else if (y) printf(" %s", [y UTF8String]); printf("\n"); }
} return 0; }
