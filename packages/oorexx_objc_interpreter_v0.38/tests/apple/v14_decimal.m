#import <Foundation/Foundation.h>
#define D(s) [NSDecimalNumber decimalNumberWithString:s]
int main(void) { @autoreleasepool {
  for (NSNumber *mode in @[@0, @1, @2, @3]) { NSDecimalNumberHandler *h = [NSDecimalNumberHandler decimalNumberHandlerWithRoundingMode:mode.unsignedIntegerValue scale:1 raiseOnExactness:NO raiseOnOverflow:NO raiseOnUnderflow:NO raiseOnDivideByZero:NO];
    for (NSString *s in @[@"1.25", @"1.35", @"1.27", @"-1.25", @"-1.21", @"3"]) printf("%s ", [D(s) decimalNumberByRoundingAccordingToBehavior:h].stringValue.UTF8String); printf("%s\n", [D(@"1") decimalNumberByDividingBy:D(@"0") withBehavior:h].stringValue.UTF8String); }
  @try { [D(@"1") decimalNumberByDividingBy:D(@"0")]; } @catch (NSException *e) { printf("%s\n", e.name.UTF8String); }
  printf("%s %s %s\n", [D(@"1.1") decimalNumberByRaisingToPower:3].stringValue.UTF8String, [D(@"12.5") decimalNumberByMultiplyingByPowerOf10:-3].stringValue.UTF8String, [D(@"1") decimalNumberByDividingBy:D(@"3")].stringValue.UTF8String);
  printf("%d %d %ld\n", [D(@"abc") isEqual:[NSDecimalNumber notANumber]], [D(@"1.50") isEqual:@1.5], (long)[D(@"2") compare:D(@"10")]);
  printf("%s %s\n", [NSDecimalNumber decimalNumberWithMantissa:12345 exponent:-2 isNegative:YES].stringValue.UTF8String, [D(@"0.1") decimalNumberByAdding:D(@"0.2")].stringValue.UTF8String);
  printf("%d %s\n", isnan([NSDecimalNumber notANumber].doubleValue) != 0, [[NSDecimalNumber notANumber] decimalNumberByAdding:D(@"1")].stringValue.UTF8String);
} return 0; }
