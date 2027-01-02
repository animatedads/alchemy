// dates at the ends of time
#import <Foundation/Foundation.h>
#include <math.h>
int main(void) { @autoreleasepool { NSDate *a = [NSDate dateWithTimeIntervalSinceReferenceDate: INFINITY], *b = [NSDate dateWithTimeIntervalSinceReferenceDate: 5], *c = [NSDate dateWithTimeIntervalSinceReferenceDate: 1e300]; printf("%g %d %d %ld\n", [a timeIntervalSinceReferenceDate], [a isEqual: b], [a isEqual: a], (long)[a compare: b]); printf("%d %g %g\n", [[NSSet setWithObjects: a, b, c, nil] containsObject: c], [[a laterDate: b] timeIntervalSinceReferenceDate], [[a earlierDate: b] timeIntervalSinceReferenceDate]); } return 0; }
