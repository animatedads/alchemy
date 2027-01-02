// expect DECLARED_LATER 5 arc
#import <Foundation/Foundation.h>
@class B;
static B *g;
int f(B *b) { g = b; return [g go]; }
@interface B : NSObject
@property int x;
- (int)go;
@end
@implementation B
- (int)go { return 4; }
@end
int main(void) { printf("%d\n", f([B new])); return 0; }
