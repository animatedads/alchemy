// expect CALL_STACK 6
#import <Foundation/Foundation.h>
#import <objc/runtime.h>

int main(void) { @autoreleasepool {
@try { @throw [NSException exceptionWithName:@"a" reason:@"b" userInfo:nil]; } @catch (NSException *e) { [e callStackSymbols]; }
} return 0; }
