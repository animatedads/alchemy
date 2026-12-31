// expect EXPRESSION_WHOLE 6
#import <Foundation/Foundation.h>
#import <objc/runtime.h>

int main(void) { @autoreleasepool {
[[NSExpression expressionWithFormat:@"7 / 2"] expressionValueWithObject:nil context:nil];
} return 0; }
