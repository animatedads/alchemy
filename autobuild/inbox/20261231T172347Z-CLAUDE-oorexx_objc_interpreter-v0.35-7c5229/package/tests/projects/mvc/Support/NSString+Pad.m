#import "NSString+Pad.h"
@implementation NSString (Pad)
- (NSString *)padTo:(NSUInteger)n { return [self stringByPaddingToLength:n withString:@"." startingAtIndex:0]; }
@end
