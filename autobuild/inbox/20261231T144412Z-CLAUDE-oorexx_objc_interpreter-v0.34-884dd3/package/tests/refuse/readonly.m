// expect READONLY 7
#import <Foundation/Foundation.h>
@interface A : NSObject
@property (readonly) int n; @end
@implementation A
@end
int main() { @autoreleasepool { A *a = [A new]; a.n = 3; } return 0; }
