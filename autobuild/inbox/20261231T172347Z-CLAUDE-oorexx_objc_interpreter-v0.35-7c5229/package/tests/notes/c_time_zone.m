// expect TIME_ZONE 6
#import <Foundation/Foundation.h>
#import <objc/runtime.h>

int main(void) { @autoreleasepool {
NSDateFormatter *f = [NSDateFormatter new]; f.dateFormat = @"HH"; [f stringFromDate:[NSDate dateWithTimeIntervalSince1970:0]];
} return 0; }
