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

@interface BankAccount : NSObject
@property (nonatomic) double balance;
@property (nonatomic) double overdraftLimit;
- (instancetype)initWithOverdraftLimit:(double)overdraftLimit;
- (BOOL)deposit:(double)amount error:(NSError **)error;
- (BOOL)withdrawal:(double)amount error:(NSError **)error;
- (BOOL)transfer:(double)amount error:(NSError **)error;
+ (BankAccount *)bankprofits;
@end

@implementation BankAccount

- (instancetype)initWithOverdraftLimit:(double)overdraftLimit {
    self = [super init];
    if (self) {
        if (overdraftLimit < -1000000 || overdraftLimit > 0) {
            return nil;   // the overdraft limit must be from -1000000 to 0
        }
        _balance = 0;
        _overdraftLimit = overdraftLimit;
    }
    return self;
}

// Pay money into a bank account.
- (BOOL)deposit:(double)amount error:(NSError **)error {
    if (amount <= 0) {
        return P42Refuse(@"an amount must be more than zero", error);
    }
    if (amount < 0 || amount > 50000) {
        return P42Refuse(@"the amount must be from 0 to 50000", error);
    }
    if (self.balance + amount > 1000000) {
        return P42Refuse(@"the balance must be from -1000000 to 1000000", error);
    }
    self.balance = self.balance + amount;
    return YES;
}

// Take money out of a bank account.
- (BOOL)withdrawal:(double)amount error:(NSError **)error {
    if (amount <= 0) {
        return P42Refuse(@"an amount must be more than zero", error);
    }
    if (amount < 0 || amount > 50000) {
        return P42Refuse(@"the amount must be from 0 to 50000", error);
    }
    if (self.balance - amount < -1000000) {
        return P42Refuse(@"the balance must be from -1000000 to 1000000", error);
    }
    if (self.balance - amount < self.overdraftLimit) {
        return P42Refuse(@"the balance must not go under the overdraft limit", error);
    }
    self.balance = self.balance - amount;
    return YES;
}

// Send money out of a bank account.
- (BOOL)transfer:(double)amount error:(NSError **)error {
    double fee = amount >= 100 ? 0.15 + amount * 0.01 : 0.30 + amount * 0;
    fee = P42Round(fee, 2, NO);
    if (amount <= 0) {
        return P42Refuse(@"an amount must be more than zero", error);
    }
    if (amount < 0 || amount > 50000) {
        return P42Refuse(@"the amount must be from 0 to 50000", error);
    }
    if (self.balance - (amount + fee) < -1000000) {
        return P42Refuse(@"the balance must be from -1000000 to 1000000", error);
    }
    if (self.balance - (amount + fee) < self.overdraftLimit) {
        return P42Refuse(@"the balance must not go under the overdraft limit", error);
    }
    if (![[BankAccount bankprofits] deposit:fee error:error]) {
        return NO;
    }
    self.balance = self.balance - amount;
    self.balance = self.balance - fee;
    return YES;
}

// One bank account for everybody: bankprofits.
+ (BankAccount *)bankprofits {
    static BankAccount *shared = nil;
    if (shared == nil) {
        shared = [[BankAccount alloc] initWithOverdraftLimit:0];
    }
    return shared;
}

@end

@interface CreditCard : BankAccount
@property (nonatomic) double cashLimit;
- (instancetype)initWithOverdraftLimit:(double)overdraftLimit;
- (BOOL)cashWithdrawal:(double)amount error:(NSError **)error;
- (BOOL)withdrawal:(double)amount error:(NSError **)error;
- (BOOL)transfer:(double)amount error:(NSError **)error;
- (BOOL)deposit:(double)amount error:(NSError **)error;
@end

@implementation CreditCard

- (instancetype)initWithOverdraftLimit:(double)overdraftLimit {
    self = [super initWithOverdraftLimit:overdraftLimit];
    if (self) {
        _cashLimit = 500;
    }
    return self;
}

// Cash withdrawal a credit card.
- (BOOL)cashWithdrawal:(double)amount error:(NSError **)error {
    if (amount <= 0) {
        return P42Refuse(@"an amount must be more than zero", error);
    }
    if (amount < 0 || amount > 50000) {
        return P42Refuse(@"the amount must be from 0 to 50000", error);
    }
    if (amount > self.cashLimit) {
        return P42Refuse(@"in a cash withdrawal the amount must not be more than the cash limit", error);
    }
    if (self.balance - amount < -1000000) {
        return P42Refuse(@"the balance must be from -1000000 to 1000000", error);
    }
    if (self.balance - amount < self.overdraftLimit) {
        return P42Refuse(@"the balance must not go under the overdraft limit", error);
    }
    self.balance = self.balance - amount;
    return YES;
}

// Take money out of a credit card.
- (BOOL)withdrawal:(double)amount error:(NSError **)error {
    if (YES) {
        return P42Refuse(@"a credit card does not permit withdrawals", error);
    }
}

// Send money out of a credit card.
- (BOOL)transfer:(double)amount error:(NSError **)error {
    if (YES) {
        return P42Refuse(@"a credit card does not permit transfers", error);
    }
}

// Pay money into a credit card.
- (BOOL)deposit:(double)amount error:(NSError **)error {
    if (amount <= 0) {
        return P42Refuse(@"an amount must be more than zero", error);
    }
    if (amount < 0 || amount > 50000) {
        return P42Refuse(@"the amount must be from 0 to 50000", error);
    }
    if (self.balance + amount > 1000000) {
        return P42Refuse(@"the balance must be from -1000000 to 1000000", error);
    }
    if (self.balance + amount > 0) {
        return P42Refuse(@"the balance must not go over 0", error);
    }
    self.balance = self.balance + amount;
    return YES;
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
        BankAccount *t1 = [[BankAccount alloc] initWithOverdraftLimit:-100];
        check(t1 != nil, "a bank account is made");
        check([t1 deposit:40 error:&error], "pay money into 40 is done");
        check(fabs(t1.balance - (40)) < 0.005, "balance is 40");
        check([t1 withdrawal:40 error:&error], "take money out of 40 is done");
        check(fabs(t1.balance - (0)) < 0.005, "balance is 0");
        before = [BankAccount bankprofits].balance;
        check([t1 transfer:40 error:&error], "send money out of 40 is done");
        check(fabs([BankAccount bankprofits].balance - before - (0.30)) < 0.005, "balance of bankprofits went up by 0.30");
        check(fabs(t1.balance - (-40.30)) < 0.005, "balance is -40.30");
        check([t1 deposit:70 error:&error], "pay money into 70 is done");
        check(fabs(t1.balance - (29.70)) < 0.005, "balance is 29.70");
        check([t1 withdrawal:70 error:&error], "take money out of 70 is done");
        check(fabs(t1.balance - (-40.30)) < 0.005, "balance is -40.30");
        before = [BankAccount bankprofits].balance;
        check(![t1 transfer:70 error:&error], "send money out of 70 is refused");
        check(fabs([BankAccount bankprofits].balance - before - (0)) < 0.005, "balance of bankprofits went up by 0");
        check(fabs(t1.balance - (-40.30)) < 0.005, "balance is -40.30");
        check(![t1 deposit:0 error:&error], "pay money into 0 is refused");
        check(fabs(t1.balance - (-40.30)) < 0.005, "balance is -40.30");
        check(![t1 withdrawal:0 error:&error], "take money out of 0 is refused");
        check(fabs(t1.balance - (-40.30)) < 0.005, "balance is -40.30");
        before = [BankAccount bankprofits].balance;
        check(![t1 transfer:0 error:&error], "send money out of 0 is refused");
        check(fabs([BankAccount bankprofits].balance - before - (0)) < 0.005, "balance of bankprofits went up by 0");
        check(fabs(t1.balance - (-40.30)) < 0.005, "balance is -40.30");
        check([t1 deposit:25 error:&error], "pay money into 25 is done");
        check(fabs(t1.balance - (-15.30)) < 0.005, "balance is -15.30");
        check([t1 withdrawal:25 error:&error], "take money out of 25 is done");
        check(fabs(t1.balance - (-40.30)) < 0.005, "balance is -40.30");
        before = [BankAccount bankprofits].balance;
        check([t1 transfer:25 error:&error], "send money out of 25 is done");
        check(fabs([BankAccount bankprofits].balance - before - (0.30)) < 0.005, "balance of bankprofits went up by 0.30");
        check(fabs(t1.balance - (-65.60)) < 0.005, "balance is -65.60");
        check([t1 deposit:150.5 error:&error], "pay money into 150.5 is done");
        check(fabs(t1.balance - (84.90)) < 0.005, "balance is 84.90");
        check([t1 withdrawal:150.5 error:&error], "take money out of 150.5 is done");
        check(fabs(t1.balance - (-65.60)) < 0.005, "balance is -65.60");
        before = [BankAccount bankprofits].balance;
        check(![t1 transfer:150.5 error:&error], "send money out of 150.5 is refused");
        check(fabs([BankAccount bankprofits].balance - before - (0)) < 0.005, "balance of bankprofits went up by 0");
        check(fabs(t1.balance - (-65.60)) < 0.005, "balance is -65.60");
        CreditCard *t2 = [[CreditCard alloc] initWithOverdraftLimit:-100];
        check(t2 != nil, "a credit card is made");
        check([t2 cashWithdrawal:40 error:&error], "cash withdrawal 40 is done");
        check(fabs(t2.balance - (-40)) < 0.005, "balance is -40");
        check(![t2 withdrawal:40 error:&error], "take money out of 40 is refused");
        check(fabs(t2.balance - (-40)) < 0.005, "balance is -40");
        check(![t2 transfer:40 error:&error], "send money out of 40 is refused");
        check(fabs(t2.balance - (-40)) < 0.005, "balance is -40");
        check([t2 deposit:40 error:&error], "pay money into 40 is done");
        check(fabs(t2.balance - (0)) < 0.005, "balance is 0");
        check([t2 cashWithdrawal:70 error:&error], "cash withdrawal 70 is done");
        check(fabs(t2.balance - (-70)) < 0.005, "balance is -70");
        check(![t2 withdrawal:70 error:&error], "take money out of 70 is refused");
        check(fabs(t2.balance - (-70)) < 0.005, "balance is -70");
        check(![t2 transfer:70 error:&error], "send money out of 70 is refused");
        check(fabs(t2.balance - (-70)) < 0.005, "balance is -70");
        check([t2 deposit:70 error:&error], "pay money into 70 is done");
        check(fabs(t2.balance - (0)) < 0.005, "balance is 0");
        check(![t2 cashWithdrawal:0 error:&error], "cash withdrawal 0 is refused");
        check(fabs(t2.balance - (0)) < 0.005, "balance is 0");
        check(![t2 withdrawal:0 error:&error], "take money out of 0 is refused");
        check(fabs(t2.balance - (0)) < 0.005, "balance is 0");
        check(![t2 transfer:0 error:&error], "send money out of 0 is refused");
        check(fabs(t2.balance - (0)) < 0.005, "balance is 0");
        check(![t2 deposit:0 error:&error], "pay money into 0 is refused");
        check(fabs(t2.balance - (0)) < 0.005, "balance is 0");
        check([t2 cashWithdrawal:25 error:&error], "cash withdrawal 25 is done");
        check(fabs(t2.balance - (-25)) < 0.005, "balance is -25");
        check(![t2 withdrawal:25 error:&error], "take money out of 25 is refused");
        check(fabs(t2.balance - (-25)) < 0.005, "balance is -25");
        check(![t2 transfer:25 error:&error], "send money out of 25 is refused");
        check(fabs(t2.balance - (-25)) < 0.005, "balance is -25");
        check([t2 deposit:25 error:&error], "pay money into 25 is done");
        check(fabs(t2.balance - (0)) < 0.005, "balance is 0");
        check(![t2 cashWithdrawal:150.5 error:&error], "cash withdrawal 150.5 is refused");
        check(fabs(t2.balance - (0)) < 0.005, "balance is 0");
        check(![t2 withdrawal:150.5 error:&error], "take money out of 150.5 is refused");
        check(fabs(t2.balance - (0)) < 0.005, "balance is 0");
        check(![t2 transfer:150.5 error:&error], "send money out of 150.5 is refused");
        check(fabs(t2.balance - (0)) < 0.005, "balance is 0");
        check(![t2 deposit:150.5 error:&error], "pay money into 150.5 is refused");
        check(fabs(t2.balance - (0)) < 0.005, "balance is 0");
    }
    if (fails == 0) {
        printf("PASS objc: %d checks\n", checks);
    } else {
        printf("FAIL objc: %d of %d checks failed\n", fails, checks);
    }
    return fails;
}
