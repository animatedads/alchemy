// expect NO_BYTE_ORDER_MARK 6
#import <Foundation/Foundation.h>
#import <objc/runtime.h>

int main(void) { @autoreleasepool {
char b[] = {65, 0}; [[NSString alloc] initWithBytes:b length:2 encoding:NSUnicodeStringEncoding];
} return 0; }
