// expect EQUAL_WITHOUT_HASH 9
#import <Foundation/Foundation.h>
@interface K : NSObject <NSCopying>
@end
@implementation K
- (id)copyWithZone:(NSZone *)z { return self; }
- (BOOL)isEqual:(id)o { return YES; }
@end
int main() { @autoreleasepool { NSMutableDictionary *d = [NSMutableDictionary dictionary]; d[[K new]] = @1; } return 0; }
