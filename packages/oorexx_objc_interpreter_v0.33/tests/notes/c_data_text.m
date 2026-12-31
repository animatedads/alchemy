// expect DATA_TEXT 6
#import <Foundation/Foundation.h>
#import <objc/runtime.h>

int main(void) { @autoreleasepool {
NSLog(@"%@", [NSData data]);
} return 0; }
