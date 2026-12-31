// expect DECLARED_LATER 13 arc
#import <Foundation/Foundation.h>
@class B;
@interface A : NSObject
@property (strong) B *b;
@end
@implementation A
@end
@interface C : A
@end
@implementation C
@end
int f(B *b) { C *a = [C new]; a.b = b; return [a.b go]; }
@interface B : NSObject
@property int x;
- (int)go;
@end
@implementation B
- (int)go { return 4; }
@end
int main(void) { printf("%d\n", f([B new])); return 0; }
