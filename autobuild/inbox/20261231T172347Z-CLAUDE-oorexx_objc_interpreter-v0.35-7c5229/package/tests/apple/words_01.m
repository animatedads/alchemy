#import <Foundation/Foundation.h>
NS_ASSUME_NONNULL_BEGIN @interface A : NSObject - (instancetype)initWithN:(int)n NS_DESIGNATED_INITIALIZER; - (instancetype)init NS_UNAVAILABLE; + (instancetype)new NS_UNAVAILABLE; @end NS_ASSUME_NONNULL_END @implementation A - (instancetype)initWithN:(int)n { return [super init]; } @end
int main(void) { [[A alloc] initWithN:1];
return 0; }
