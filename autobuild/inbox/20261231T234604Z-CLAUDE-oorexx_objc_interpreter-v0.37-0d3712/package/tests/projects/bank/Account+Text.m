#import "Account.h"
@implementation Account (Text)
- (NSString *)money { return [NSString stringWithFormat:@"%ld.%02ld", self.cents / 100, self.cents % 100]; }
@end
