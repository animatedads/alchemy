#import <Foundation/Foundation.h>
static NSString *const BankErrorDomain = @"BankError";
@interface Account : NSObject { @protected double _balance; } - (BOOL)withdraw:(double)x error:(NSError **)e; - (void)deposit:(double)x; - (double)balance; @end
@implementation Account
- (void)deposit:(double)x { if (x <= 0) @throw [NSException exceptionWithName:NSInvalidArgumentException reason:@"bad amount" userInfo:@{@"x": @(x)}]; _balance += x; }
- (BOOL)withdraw:(double)x error:(NSError **)e { if (x > _balance) { if (e) *e = [NSError errorWithDomain:BankErrorDomain code:7 userInfo:@{NSLocalizedDescriptionKey: [NSString stringWithFormat:@"short by %.2f", x - _balance]}]; return NO; } _balance -= x; return YES; }
- (double)balance { return _balance; } @end
@interface Savings : Account @property double rate; - (void)accrue; @end
@implementation Savings - (void)accrue { _balance *= 1 + self.rate; } - (BOOL)withdraw:(double)x error:(NSError **)e { if (x > 100) { if (e != NULL) *e = [NSError errorWithDomain:BankErrorDomain code:8 userInfo:nil]; return NO; } return [super withdraw:x error:e]; } @end
int main() { @autoreleasepool { Savings *s = [[Savings alloc] init]; s.rate = 0.05; [s deposit:200]; [s accrue]; NSError *e = nil; BOOL ok = [s withdraw:150 error:&e]; printf("%d %ld %s\n", ok, (long)e.code, e.domain.UTF8String); ok = [s withdraw:50 error:NULL]; printf("%d %.2f\n", ok, s.balance); Account *a = [Account new]; if (![a withdraw:1 error:&e]) printf("%s\n", e.localizedDescription.UTF8String); @try { [a deposit:-1]; } @catch (NSException *x) { printf("%s %s %s\n", x.name.UTF8String, x.reason.UTF8String, [x.userInfo[@"x"] stringValue].UTF8String); } @finally { printf("fin\n"); } } return 0; }