// expect RETAIN_COUNT 6 mrc
#import <Foundation/Foundation.h>
#import <objc/runtime.h>

int main(void) { @autoreleasepool {
NSObject *o = [NSObject new]; printf("%d", (int)[o retainCount]); [o release];
} return 0; }
