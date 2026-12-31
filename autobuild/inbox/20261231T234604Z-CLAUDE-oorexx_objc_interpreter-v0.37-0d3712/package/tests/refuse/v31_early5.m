// expect DECLARED_LATER 3 arc
#import <Foundation/Foundation.h>
@interface A : NSObject <P>
@end
@implementation A
@end
@protocol P
@end
int main(void) { return 0; }
