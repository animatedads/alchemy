// expect MAY_BE_NULL 6
#import <Foundation/Foundation.h>
#import <objc/runtime.h>

int main(void) { @autoreleasepool {
CFStringGetCStringPtr(CFSTR("a"), kCFStringEncodingUTF8);
} return 0; }
