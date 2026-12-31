// Package bank. Derived from Plan42 statements. Change the statements, not this file.
// Objective-C in Apple's style: properties, initializers that may answer nil,
// actions that answer BOOL and give their reason through NSError **.
#import <Foundation/Foundation.h>
#include <math.h>

static NSString *const P42ErrorDomain = @"bank";

// An action that would break a rule changes nothing and answers NO.
static BOOL P42Refuse(NSString *rule, NSError **error) {
    if (error) {
        *error = [NSError errorWithDomain:P42ErrorDomain code:1 userInfo:@{NSLocalizedDescriptionKey: rule}];
    }
    return NO;
}

// Rounding as the statements say: a half goes away from zero, or always toward zero.
static double P42Round(double value, int places, BOOL down) {
    double scale = 1;
    for (int i = 0; i < places; i++) {
        scale = scale * 10;
    }
    double scaled = value * scale;
    if (down) {
        return (scaled < 0 ? ceil(scaled - 0.000000001) : floor(scaled + 0.000000001)) / scale;
    }
    return (scaled < 0 ? ceil(scaled - 0.5 - 0.000000001) : floor(scaled + 0.5 + 0.000000001)) / scale;
}

@interface SavingsAccount : NSObject
@property (nonatomic) double balance;
@property (nonatomic) double rate;
@property (nonatomic, readonly) double interest;
@property (nonatomic, readonly) double bonus;
@property (nonatomic, readonly) double balanceAfterAYear;
- (instancetype)init;
- (BOOL)deposit:(double)amount error:(NSError **)error;
- (BOOL)withdrawal:(double)amount error:(NSError **)error;
@end

@implementation SavingsAccount

- (instancetype)init {
    self = [super init];
    if (self) {
        _balance = 1000;
        _rate = 3.75;
    }
    return self;
}

// Pay money into a savings account.
- (BOOL)deposit:(double)amount error:(NSError **)error {
    if (amount <= 0) {
        return P42Refuse(@"an amount must be more than zero", error);
    }
    if (amount < 0 || amount > 50000) {
        return P42Refuse(@"the amount must be from 0 to 50000", error);
    }
    if (self.balance + amount > 1000000) {
        return P42Refuse(@"the balance must be from 0 to 1000000", error);
    }
    self.balance = self.balance + amount;
    return YES;
}

// Take money out of a savings account.
- (BOOL)withdrawal:(double)amount error:(NSError **)error {
    if (amount <= 0) {
        return P42Refuse(@"an amount must be more than zero", error);
    }
    if (amount < 0 || amount > 50000) {
        return P42Refuse(@"the amount must be from 0 to 50000", error);
    }
    if (self.balance - amount < 0) {
        return P42Refuse(@"the balance must be from 0 to 1000000", error);
    }
    self.balance = self.balance - amount;
    return YES;
}

// The interest is the balance times the rate divided by 100.
- (double)interest {
    double value = self.balance;
    value = value * self.rate;
    value = value / 100;
    return P42Round(value, 2, NO);
}

// The bonus is 5 percent of the interest plus 1.
- (double)bonus {
    double value = (self.interest * 5 / 100);
    value = value + 1;
    return P42Round(value, 2, NO);
}

// The balance after a year is the balance plus the interest plus the bonus.
- (double)balanceAfterAYear {
    double value = self.balance;
    value = value + self.interest;
    value = value + self.bonus;
    return P42Round(value, 2, NO);
}

@end

static int checks = 0;
static int fails = 0;

static void check(BOOL ok, const char *label) {
    checks = checks + 1;
    if (!ok) {
        fails = fails + 1;
        printf("FAIL %s\n", label);
    }
}

int main(void) {
    @autoreleasepool {
        NSError *error = nil;
        double before = 0;
        SavingsAccount *t1 = [[SavingsAccount alloc] init];
        check(t1 != nil, "a savings account is made");
        check([t1 deposit:5 error:&error], "pay money into 5 is done");
        check(fabs(t1.balance - (1005)) < 0.005, "balance is 1005");
        SavingsAccount *t2 = [[SavingsAccount alloc] init];
        check(t2 != nil, "a savings account is made");
        check(![t2 deposit:0 error:&error], "pay money into 0 is refused");
        check(fabs(t2.balance - (1000)) < 0.005, "balance is 1000");
        SavingsAccount *t3 = [[SavingsAccount alloc] init];
        check(t3 != nil, "a savings account is made");
        check(![t3 deposit:50001 error:&error], "pay money into 50001 is refused");
        check(fabs(t3.balance - (1000)) < 0.005, "balance is 1000");
        SavingsAccount *t4 = [[SavingsAccount alloc] init];
        check(t4 != nil, "a savings account is made");
        check([t4 deposit:5 error:&error], "pay money into 5 is done");
        check([t4 withdrawal:3 error:&error], "take money out of 3 is done");
        check(fabs(t4.balance - (1002)) < 0.005, "balance is 1002");
        SavingsAccount *t5 = [[SavingsAccount alloc] init];
        check(t5 != nil, "a savings account is made");
        check(![t5 withdrawal:0 error:&error], "take money out of 0 is refused");
        check(fabs(t5.balance - (1000)) < 0.005, "balance is 1000");
        SavingsAccount *t6 = [[SavingsAccount alloc] init];
        check(t6 != nil, "a savings account is made");
        check(![t6 withdrawal:50001 error:&error], "take money out of 50001 is refused");
        check(fabs(t6.balance - (1000)) < 0.005, "balance is 1000");
    }
    if (fails == 0) {
        printf("PASS objc: %d checks\n", checks);
    } else {
        printf("FAIL objc: %d of %d checks failed\n", fails, checks);
    }
    return fails;
}
