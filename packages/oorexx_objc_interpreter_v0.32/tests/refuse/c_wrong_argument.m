// expect WRONG_ARGUMENT 6
#import <Foundation/Foundation.h>
#import <objc/runtime.h>

int main(void) { @autoreleasepool {
[[NSDecimalNumber one] decimalNumberByAdding:(id)@"b"];
} return 0; }
