#import <Foundation/Foundation.h>
NS_ROOT_CLASS @interface R + (int)n; @end @implementation R + (int)n { return 4; } @end NS_SWIFT_SENDABLE @interface Q : NSObject @end @implementation Q @end
int main(void) { printf("%d\n", [R n]);
return 0; }
