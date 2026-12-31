// expect NO_ORDER 6
#import <Foundation/Foundation.h>
int main(void) { @autoreleasepool {
 NSDictionary *d = @{@"b":@1, @"a":@2};
 for (id k in d) printf("%s ", [k UTF8String]);
 for (id k in d.allKeys) printf("%s ", [k UTF8String]);
 NSDateFormatter *f = [NSDateFormatter new]; f.dateFormat = @"yyyy-MM-dd HH:mm"; printf("%.0f\n", [f dateFromString:@"2001-01-01 01:00"].timeIntervalSinceReferenceDate);
 int a = 0, b = 1; id x; if (a = b) printf("x"); if (x = @1) printf("y"); NSString *no = nil; printf("%d\n", (int)no.length);
 } return 0; }
