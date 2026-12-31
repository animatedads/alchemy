// expect DECLARED_LATER 4 arc
#import <Foundation/Foundation.h>
@class B;
int f(B *b) { for (B *q in @[b]) return [q go]; return 0; }
@interface B : NSObject
@property int x;
- (int)go;
@end
@implementation B
- (int)go { return 4; }
@end
int main(void) { printf("%d\n", f([B new])); return 0; }
