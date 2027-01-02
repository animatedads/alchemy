#import <Foundation/Foundation.h>
static void p(const char *n, NSDecimal d, NSCalculationError e) { printf("%s %s %d\n", n, NSDecimalString(&d, nil).UTF8String, (int)e); }
int main(void) { @autoreleasepool {
  NSDecimal a = [[NSDecimalNumber decimalNumberWithString:@"10.25"] decimalValue], b = [[NSDecimalNumber decimalNumberWithString:@"-3"] decimalValue], r, z = [@0 decimalValue]; NSCalculationError e;
  e = NSDecimalAdd(&r, &a, &b, NSRoundPlain); p("add", r, e); e = NSDecimalSubtract(&r, &a, &b, NSRoundPlain); p("sub", r, e); e = NSDecimalMultiply(&r, &a, &b, NSRoundPlain); p("mul", r, e); e = NSDecimalDivide(&r, &a, &b, NSRoundPlain); printf("%d\n", (int)e);
  e = NSDecimalDivide(&r, &a, &z, NSRoundPlain); printf("%d %d\n", (int)e, NSDecimalIsNotANumber(&r)); e = NSDecimalPower(&r, &a, 3, NSRoundPlain); p("pow", r, e); e = NSDecimalMultiplyByPowerOf10(&r, &a, 4, NSRoundPlain); p("p10", r, e); e = NSDecimalMultiplyByPowerOf10(&r, &a, -4, NSRoundPlain); p("p-10", r, e);
  const char *t[] = {"2.345", "-2.345", "2.355", "1234.5"}; for (int i = 0; i < 4; i++) for (int m = 0; m < 4; m++) { NSDecimal x = [[NSDecimalNumber decimalNumberWithString:@(t[i])] decimalValue]; NSDecimalRound(&r, &x, 2, m); p("round", r, 0); NSDecimalRound(&r, &x, 0, m); p("whole", r, 0); }
  printf("%ld %ld %ld\n", (long)NSDecimalCompare(&a, &b), (long)NSDecimalCompare(&b, &a), (long)NSDecimalCompare(&a, &a)); NSDecimalCopy(&r, &a); p("copy", r, 0); r = b; p("assign", r, 0); printf("%s\n", [NSDecimalNumber decimalNumberWithDecimal:a].description.UTF8String);
  NSScanner *s = [NSScanner scannerWithString:@" 12.50 kg"]; NSDecimal q; printf("%d ", [s scanDecimal:&q]); p("scan", q, 0); NSDecimal l[2] = {a, b}; NSDecimalAdd(&l[0], &l[0], &l[1], NSRoundPlain); p("array", l[0], 0); printf("%zu\n", sizeof(NSDecimal) >= 20);
} return 0; }
