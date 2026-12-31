#import <Foundation/Foundation.h>
#import <objc/runtime.h>
@interface Holder : NSObject @property int n; @end @implementation Holder @end
int main(void) { @autoreleasepool {
  NSDate *z = [NSDate dateWithTimeIntervalSince1970:1000], *d = [[NSDate alloc] initWithTimeIntervalSince1970:1500.5], *r = [NSDate dateWithTimeIntervalSinceReferenceDate:10], *q = [[NSDate alloc] initWithTimeInterval:-20 sinceDate:z];
  printf("%.1f %.1f %.1f %.1f %d\n", d.timeIntervalSince1970, r.timeIntervalSince1970, q.timeIntervalSince1970, [d timeIntervalSinceDate:z], [NSDate timeIntervalSinceReferenceDate] > 0);
  NSError *e = [NSError errorWithDomain:@"D" code:4 userInfo:@{NSLocalizedFailureReasonErrorKey: @"why", NSLocalizedRecoverySuggestionErrorKey: @"do"}];
  printf("%s %s\n", e.localizedFailureReason.UTF8String, e.localizedRecoverySuggestion.UTF8String);
  NSMutableCharacterSet *s = [NSMutableCharacterSet characterSetWithCharactersInString:@"abc"];
  s = [[NSCharacterSet characterSetWithCharactersInString:@"abcxyz"] mutableCopy];
  [s addCharactersInString:@"-_"]; [s removeCharactersInString:@"b"]; [s addCharactersInRange:NSMakeRange('0', 3)]; [s formUnionWithCharacterSet:[NSCharacterSet whitespaceCharacterSet]];
  const char *t = "ab-_ 03q"; for (int i = 0; t[i]; i++) printf("%d", [s characterIsMember:t[i]]); printf("\n");
  printf("%s\n", [[@"a b--c0xq9" componentsSeparatedByCharactersInSet:s] componentsJoinedByString:@"|"].UTF8String);
  [s invert]; for (int i = 0; t[i]; i++) printf("%d", [s characterIsMember:t[i]]); printf(" %d\n", [s characterIsMember:0x416]);
  [s formIntersectionWithCharacterSet:[NSCharacterSet letterCharacterSet]]; printf("%d%d%d%d\n", [s characterIsMember:'q'], [s characterIsMember:'a'], [s characterIsMember:'9'], [s characterIsMember:0x416]);
  printf("%d %d\n", [[NSCharacterSet alphanumericCharacterSet] isSupersetOfSet:[NSCharacterSet decimalDigitCharacterSet]], [[NSCharacterSet decimalDigitCharacterSet] isSupersetOfSet:[NSCharacterSet alphanumericCharacterSet]]);
  Holder *h = [Holder new], *none = nil;
  __typeof__([h isMemberOfClass:[Holder class]]) b = [h isMemberOfClass:[Holder class]]; 
  printf("%zu %zu %d %.1f %d\n", sizeof(b), sizeof([z timeIntervalSince1970]), b, [(NSDate *)none timeIntervalSince1970], [none isMemberOfClass:[Holder class]]);
  printf("%s %s\n", _Generic([z timeIntervalSince1970], double: "double", default: "other"), _Generic([@[] isEqualToArray:@[]], BOOL: "BOOL", default: "other"));
  @try { [h doesNotRecognizeSelector:@selector(foo)]; } @catch (NSException *x) { printf("%s\n", x.name.UTF8String); }
  @try { (void)[NSNotification notificationWithName:@"N" object:h userInfo:@{@"k": @1}]; printf("%d\n", [h forwardingTargetForSelector:@selector(foo)] == nil); } @finally { }
} return 0; }
