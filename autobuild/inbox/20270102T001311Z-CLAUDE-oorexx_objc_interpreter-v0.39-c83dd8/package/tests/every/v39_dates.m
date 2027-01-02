// what a date gives back: a double counted from 2001, whatever it was made from
#import <Foundation/Foundation.h>
int main(void) { @autoreleasepool {
  double t[] = {0.1, -0.1, 1.5, 0.3, 1e-6, 1760000000.123456, 781692800.123456, 1700000000.1, 1e15, 1e20, -63113817600.0, 86400.7};
  for (int i = 0; i < 12; i++) { NSDate *a = [NSDate dateWithTimeIntervalSince1970: t[i]], *b = [NSDate dateWithTimeIntervalSinceReferenceDate: t[i]];
    printf("%.17g: %.17g %.17g | %.17g %.17g\n", t[i], a.timeIntervalSince1970, a.timeIntervalSinceReferenceDate, b.timeIntervalSince1970, b.timeIntervalSinceReferenceDate);
    NSDate *c = [b dateByAddingTimeInterval: 0.1], *d = [NSDate dateWithTimeInterval: 0.1 sinceDate: b], *e = [[NSDate alloc] initWithTimeInterval: 0.1 sinceDate: a];
    printf("  %.17g %d %.17g %.17g\n", [c timeIntervalSinceDate: b], [c isEqual: d], [e timeIntervalSinceDate: a], [a timeIntervalSinceDate: b]);
    NSDate *k = [NSKeyedUnarchiver unarchiveObjectWithData: [NSKeyedArchiver archivedDataWithRootObject: b]]; printf("  %d %d\n", [k isEqual: b], k.hash == b.hash); }
  NSDate *n = [NSDate date]; printf("%d %d\n", [[NSDate dateWithTimeIntervalSinceReferenceDate: n.timeIntervalSinceReferenceDate] isEqual: n], [[n copy] isEqual: n]);
} return 0; }
