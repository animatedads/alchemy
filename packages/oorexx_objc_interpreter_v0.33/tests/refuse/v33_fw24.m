// expect DECLARED_LATER 14 arc
#import <Foundation/Foundation.h>
@class B;
@interface A : NSObject
- (B *)pick:(B *)b;
@end
@implementation A
- (B *)pick:(B *)b { return b; }
@end
@interface C : A
@end
@implementation C
@end
int f(B *b) { return [[C new] pick:b].x + 4; }
@interface B : NSObject
@property int x;
- (int)go;
@end
@implementation B
- (int)go { return 4; }
@end
int main(void) { printf("%d\n", f([B new])); return 0; }
