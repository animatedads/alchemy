#import "Account.h"
#import "Log.h"
NSString * const AccountErrorDomain = @"account";
static int shared = 0;
static NSError *fail(AccountError c) { return [NSError errorWithDomain:AccountErrorDomain code:c userInfo:nil]; }
@interface Account () @property (readwrite) long cents; @end
@implementation Account
- (id)init { if ((self = [super init])) _cents = 1000 * ++shared; return self; }
- (void)move:(long)c to:(Account *)to done:(Done)done { DLog(@"%ld", c); if (c <= 0) { done(NO, fail(AccountErrorAmount)); return; } if (c > self.cents) return done(NO, fail(AccountErrorFunds)); self.cents -= c; to.cents += c; Log(@"moved %ld", c); done(YES, nil); }
@end
