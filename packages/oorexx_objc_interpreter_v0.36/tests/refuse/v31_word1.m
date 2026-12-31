// expect PARSE 4 arc
#import <Foundation/Foundation.h>
@interface A : NSObject
- (int)go:(double)int;
@end
@implementation A
- (int)go:(double)int { return 1; }
@end
int main(void) { return 0; }
