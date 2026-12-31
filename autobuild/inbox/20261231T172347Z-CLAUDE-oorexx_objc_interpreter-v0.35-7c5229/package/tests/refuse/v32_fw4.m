// expect DECLARED_LATER 8 arc
#import <Foundation/Foundation.h>
@class B;
@interface A : NSObject { @public B *b; }
- (int)run;
@end
@implementation A
- (int)run { return [b go]; }
@end
int f(B *b) { A *a = [A new]; a->b = b; return [a run]; }
@interface B : NSObject
@property int x;
- (int)go;
@end
@implementation B
- (int)go { return 4; }
@end
int main(void) { printf("%d\n", f([B new])); return 0; }
