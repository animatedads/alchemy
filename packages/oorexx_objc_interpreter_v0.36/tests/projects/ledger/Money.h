#import <Foundation/Foundation.h>
typedef long long cents;
typedef enum _Side { Debit = 'D', Credit = 'C' } Side;
#define kLedgerDidPost @"LedgerDidPost"
#define SAFE_RELEASE(x) do { [(x) release]; (x) = nil; } while (0)
#define ASSIGN_COPY(var, value) ({ id old_ = (var); (var) = [(value) copy]; [old_ release]; (var); })
#define SYNTH(cls) static cls *shared##cls = nil; + (cls *)shared##cls { @synchronized (self) { if (shared##cls == nil) shared##cls = [[super allocWithZone:NULL] init]; } return shared##cls; } + (id)allocWithZone:(NSZone *)z { return [[self shared##cls] retain]; } - (id)retain { return self; } - (NSUInteger)retainCount { return NSUIntegerMax; } - (oneway void)release { } - (id)autorelease { return self; }
@interface NSString (Money) + (NSString *)stringWithCents:(cents)c; - (cents)centsValue; @end
@interface Entry : NSObject <NSCopying> { @protected Side _side; cents _amount; NSString *_account; } @property (readonly) Side side; @property (readonly) cents amount; @property (copy) NSString *account; + (id)entry:(Side)s :(cents)c :(NSString *)a; - (cents)signedAmount; @end
