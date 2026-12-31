// expect FILES 6
#import <Foundation/Foundation.h>
#import <objc/runtime.h>

int main(void) { @autoreleasepool {
[NSData dataWithContentsOfFile:@"/x"];
} return 0; }
