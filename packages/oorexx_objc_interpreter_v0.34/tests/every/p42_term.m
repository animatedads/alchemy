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
@property (nonatomic) double limit;
- (instancetype)initWithLimit:(double)limit;
- (BOOL)deposit:(double)amount error:(NSError **)error;
- (BOOL)withdrawal:(double)amount error:(NSError **)error;
+ (BankAccount *)bankprofits;
@end

@implementation BankAccount

- (instancetype)initWithLimit:(double)limit {
    self = [super init];
    if (self) {
        if (limit < -1000000 || limit > 0) {
            return nil;   // the limit must be from -1000000 to 0
        }
        _balance = 0;
        _limit = limit;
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
    if (self.balance - amount < self.limit) {
        return P42Refuse(@"the balance must not go under the limit", error);
    }
    self.balance = self.balance - amount;
    return YES;
}

// One bank account for everybody: bankprofits.
+ (BankAccount *)bankprofits {
    static BankAccount *shared = nil;
    if (shared == nil) {
        shared = [[BankAccount alloc] initWithLimit:0];
    }
    return shared;
}

@end

@interface FixedTermDeposit : BankAccount
@property (nonatomic) double noWithdrawalsDate;
@property (nonatomic) double earlyWithdrawalFee;
- (instancetype)initWithLimit:(double)limit noWithdrawalsDate:(double)noWithdrawalsDate;
- (BOOL)withdrawal:(double)amount today:(double)today error:(NSError **)error;
@end

@implementation FixedTermDeposit

- (instancetype)initWithLimit:(double)limit noWithdrawalsDate:(double)noWithdrawalsDate {
    self = [super initWithLimit:limit];
    if (self) {
        _noWithdrawalsDate = noWithdrawalsDate;
        _earlyWithdrawalFee = 25;
    }
    return self;
}

// Take money out of a fixed term deposit.
- (BOOL)withdrawal:(double)amount today:(double)today error:(NSError **)error {
    double due = today < self.noWithdrawalsDate ? self.earlyWithdrawalFee : 0;
    if (amount <= 0) {
        return P42Refuse(@"an amount must be more than zero", error);
    }
    if (amount < 0 || amount > 50000) {
        return P42Refuse(@"the amount must be from 0 to 50000", error);
    }
    if (self.balance - (amount + due) < -1000000) {
        return P42Refuse(@"the balance must be from -1000000 to 1000000", error);
    }
    if (self.balance - (amount + due) < self.limit) {
        return P42Refuse(@"the balance must not go under the limit", error);
    }
    if (due > 0) {
        if (![[BankAccount bankprofits] deposit:due error:error]) {
            return NO;
        }
    }
    self.balance = self.balance - amount;
    self.balance = self.balance - due;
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
        BankAccount *t1 = [[BankAccount alloc] initWithLimit:0];
        check(t1 != nil, "a bank account is made");
        check([t1 deposit:5 error:&error], "pay money into 5 is done");
        check(fabs(t1.balance - (5)) < 0.005, "balance is 5");
        BankAccount *t2 = [[BankAccount alloc] initWithLimit:0];
        check(t2 != nil, "a bank account is made");
        check(![t2 deposit:0 error:&error], "pay money into 0 is refused");
        check(fabs(t2.balance - (0)) < 0.005, "balance is 0");
        BankAccount *t3 = [[BankAccount alloc] initWithLimit:0];
        check(t3 != nil, "a bank account is made");
        check(![t3 deposit:50001 error:&error], "pay money into 50001 is refused");
        check(fabs(t3.balance - (0)) < 0.005, "balance is 0");
        BankAccount *t4 = [[BankAccount alloc] initWithLimit:0];
        check(t4 != nil, "a bank account is made");
        check([t4 deposit:5 error:&error], "pay money into 5 is done");
        check([t4 withdrawal:3 error:&error], "take money out of 3 is done");
        check(fabs(t4.balance - (2)) < 0.005, "balance is 2");
        check(![t4 withdrawal:15 error:&error], "take money out of 15 is refused");
        check(fabs(t4.balance - (2)) < 0.005, "balance is 2");
        BankAccount *t5 = [[BankAccount alloc] initWithLimit:0];
        check(t5 != nil, "a bank account is made");
        check(![t5 withdrawal:0 error:&error], "take money out of 0 is refused");
        check(fabs(t5.balance - (0)) < 0.005, "balance is 0");
        BankAccount *t6 = [[BankAccount alloc] initWithLimit:0];
        check(t6 != nil, "a bank account is made");
        check(![t6 withdrawal:50001 error:&error], "take money out of 50001 is refused");
        check(fabs(t6.balance - (0)) < 0.005, "balance is 0");
        FixedTermDeposit *t7 = [[FixedTermDeposit alloc] initWithLimit:-100 noWithdrawalsDate:20270701];
        check(t7 != nil, "a fixed term deposit is made");
        before = [BankAccount bankprofits].balance;
        check([t7 withdrawal:40 today:20270630 error:&error], "take money out of 40 is done");
        check(fabs([BankAccount bankprofits].balance - before - (25)) < 0.005, "balance of bankprofits went up by 25");
        check(fabs(t7.balance - (-65)) < 0.005, "balance is -65");
        check([t7 deposit:40 error:&error], "pay money into 40 is done");
        check(fabs(t7.balance - (-25)) < 0.005, "balance is -25");
        before = [BankAccount bankprofits].balance;
        check(![t7 withdrawal:70 today:20270630 error:&error], "take money out of 70 is refused");
        check(fabs([BankAccount bankprofits].balance - before - (0)) < 0.005, "balance of bankprofits went up by 0");
        check(fabs(t7.balance - (-25)) < 0.005, "balance is -25");
        check([t7 deposit:70 error:&error], "pay money into 70 is done");
        check(fabs(t7.balance - (45)) < 0.005, "balance is 45");
        before = [BankAccount bankprofits].balance;
        check(![t7 withdrawal:0 today:20270701 error:&error], "take money out of 0 is refused");
        check(fabs([BankAccount bankprofits].balance - before - (0)) < 0.005, "balance of bankprofits went up by 0");
        check(fabs(t7.balance - (45)) < 0.005, "balance is 45");
        check(![t7 deposit:0 error:&error], "pay money into 0 is refused");
        check(fabs(t7.balance - (45)) < 0.005, "balance is 45");
        before = [BankAccount bankprofits].balance;
        check([t7 withdrawal:25 today:20270701 error:&error], "take money out of 25 is done");
        check(fabs([BankAccount bankprofits].balance - before - (0)) < 0.005, "balance of bankprofits went up by 0");
        check(fabs(t7.balance - (20)) < 0.005, "balance is 20");
        check([t7 deposit:25 error:&error], "pay money into 25 is done");
        check(fabs(t7.balance - (45)) < 0.005, "balance is 45");
        before = [BankAccount bankprofits].balance;
        check(![t7 withdrawal:150.5 today:20270701 error:&error], "take money out of 150.5 is refused");
        check(fabs([BankAccount bankprofits].balance - before - (0)) < 0.005, "balance of bankprofits went up by 0");
        check(fabs(t7.balance - (45)) < 0.005, "balance is 45");
        check([t7 deposit:150.5 error:&error], "pay money into 150.5 is done");
        check(fabs(t7.balance - (195.5)) < 0.005, "balance is 195.5");
    }
    if (fails == 0) {
        printf("PASS objc: %d checks\n", checks);
    } else {
        printf("FAIL objc: %d of %d checks failed\n", fails, checks);
    }
    return fails;
}
