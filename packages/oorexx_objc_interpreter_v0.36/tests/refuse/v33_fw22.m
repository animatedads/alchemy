// expect DECLARED_LATER 10 arc
#import <Foundation/Foundation.h>
@class B;
@interface A : NSObject
+ (B *)keep:(B *)b;
@end
@implementation A
+ (B *)keep:(B *)b { return b; }
@end
int f(B *b) { return [[A keep:b] go]; }
@interface B : NSObject
@property int x;
- (int)go;
@end
@implementation B
- (int)go { return 4; }
@end
int main(void) { printf("%d\n", f([B new])); return 0; }
