// expect KVC_COPY 6
#import <Foundation/Foundation.h>
#import <objc/runtime.h>
@interface A : NSObject @end @implementation A - (NSUInteger)countOfK { return 1; } - (id)objectInKAtIndex:(NSUInteger)i { return @1; } @end
int main(void) { @autoreleasepool {
[[A new] valueForKey:@"k"];
} return 0; }
