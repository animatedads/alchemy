#import <Foundation/Foundation.h>
int main(void) { @autoreleasepool {
NSDate *d = [NSDate dateWithString:@"2001-03-24 10:45:32 +0600"]; printf("%.0f\n", [d timeIntervalSince1970]); NSDate *e = [[NSDate alloc] initWithString:@"1999-12-31 23:59:59 -0800"]; printf("%.0f %s\n", [e timeIntervalSince1970], [[e description] UTF8String]);
NSDate *z = [NSDate dateWithString:@"rubbish"]; printf("%d\n", z == nil);
} return 0; }
