// expect RETAIN_CYCLE 7
#import <Foundation/Foundation.h>
@interface P : NSObject
@property (strong) P *kid, *parent; @end
@implementation P
@end
int main() { @autoreleasepool { P *a = [P new], *b = [P new]; a.kid = b; b.parent = a; } return 0; }
