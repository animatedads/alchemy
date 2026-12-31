// expect DECLARED_LATER 8 arc
#import <Foundation/Foundation.h>
@class B;
@interface A : NSObject
- (int)go;
@end
@implementation A
- (int)go { return [B two]; }
@end
@interface B : NSObject
+ (int)two;
@end
@implementation B
+ (int)two { return 2; }
@end
int main(void) { printf("%d\n", [[A new] go]); return 0; }
