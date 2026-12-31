#import <Foundation/Foundation.h>
@class B;
@interface A : NSObject
- (id)pick:(B *)b;
@end
@implementation A
- (id)pick:(B *)b { return b; }
@end
int f(B *b) { return [[[[A alloc] init] pick:b] hash] ? 4 : 4; }
@interface B : NSObject
@property int x;
- (int)go;
@end
@implementation B
- (int)go { return 4; }
@end
int main(void) { printf("%d\n", f([B new])); return 0; }
