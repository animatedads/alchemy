// expect DECLARED_LATER 5 arc
#import <Foundation/Foundation.h>
@class B;
B *via(B *b);
int f(B *b) { return [via(b) go]; }
@interface B : NSObject
@property int x;
- (int)go;
@end
@implementation B
- (int)go { return 4; }
@end
int main(void) { printf("%d\n", f([B new])); return 0; }
B *via(B *b) { return b; }
