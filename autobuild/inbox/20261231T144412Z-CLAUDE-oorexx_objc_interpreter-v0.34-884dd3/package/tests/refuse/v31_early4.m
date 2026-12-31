// expect DECLARED_LATER 3 arc
#import <Foundation/Foundation.h>
@interface A : B
@end
@implementation A
@end
@interface B : NSObject
@end
@implementation B
@end
int main(void) { return 0; }
