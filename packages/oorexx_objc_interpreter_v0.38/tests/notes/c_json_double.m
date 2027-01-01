// expect JSON_DOUBLE 6
#import <Foundation/Foundation.h>
#import <objc/runtime.h>

int main(void) { @autoreleasepool {
[NSJSONSerialization dataWithJSONObject:@[@0.1] options:0 error:NULL];
} return 0; }
