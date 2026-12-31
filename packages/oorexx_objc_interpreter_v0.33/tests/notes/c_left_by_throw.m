// expect LEFT_BY_THROW 6
#import <Foundation/Foundation.h>
#import <objc/runtime.h>
@interface A : NSObject @end @implementation A - (void)f { [NSException raise:@"a" format:@"b"]; } @end
int main(void) { @autoreleasepool {
@try { [[A new] f]; } @catch (id e) { }
} return 0; }
