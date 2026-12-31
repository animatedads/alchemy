// expect DECIMAL_TEXT 6
#import <Foundation/Foundation.h>
#import <objc/runtime.h>

int main(void) { @autoreleasepool {
[NSDecimalNumber decimalNumberWithString:@"12abc"];
} return 0; }
