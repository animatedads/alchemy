// expect NO_SUPER_DEALLOC 6
#import <Foundation/Foundation.h>
@interface A : NSObject
@end
@implementation A
- (void)dealloc { printf("d\n"); }
@end
int main() { A *a = [A new]; [a release]; return 0; }
