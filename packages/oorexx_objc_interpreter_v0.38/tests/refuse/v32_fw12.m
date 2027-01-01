// expect DECLARED_LATER 4 arc
#import <Foundation/Foundation.h>
@class B;
int f(B *b) { B *c = b; { int b = 1; (void)b; } return [c go]; }
@interface B : NSObject
@property int x;
- (int)go;
@end
@implementation B
- (int)go { return 4; }
@end
int main(void) { printf("%d\n", f([B new])); return 0; }
