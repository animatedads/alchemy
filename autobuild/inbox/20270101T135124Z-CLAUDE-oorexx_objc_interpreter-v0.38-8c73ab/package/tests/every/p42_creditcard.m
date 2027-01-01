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

// Put money into a bank account.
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

@end

@interface CreditCard : BankAccount
@property (nonatomic) double cashLimit;
@property (nonatomic) double paymentLimit;
- (instancetype)initWithLimit:(double)limit;
- (BOOL)cashWithdrawal:(double)amount error:(NSError **)error;
- (BOOL)paymentWithdrawal:(double)amount error:(NSError **)error;
- (BOOL)withdrawal:(double)amount error:(NSError **)error;
- (BOOL)deposit:(double)amount error:(NSError **)error;
@end

@implementation CreditCard

- (instancetype)initWithLimit:(double)limit {
    self = [super initWithLimit:limit];
    if (self) {
        _cashLimit = 50;
        _paymentLimit = 200;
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
    if (self.balance - amount < self.limit) {
        return P42Refuse(@"the balance must not go under the limit", error);
    }
    self.balance = self.balance - amount;
    return YES;
}

// Payment withdrawal a credit card.
- (BOOL)paymentWithdrawal:(double)amount error:(NSError **)error {
    if (amount <= 0) {
        return P42Refuse(@"an amount must be more than zero", error);
    }
    if (amount < 0 || amount > 50000) {
        return P42Refuse(@"the amount must be from 0 to 50000", error);
    }
    if (amount > self.paymentLimit) {
        return P42Refuse(@"in a payment withdrawal the amount must not be more than the payment limit", error);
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

// Take money out of a credit card.
- (BOOL)withdrawal:(double)amount error:(NSError **)error {
    if (YES) {
        return P42Refuse(@"a credit card does not permit withdrawals", error);
    }
}

// Put money into a credit card.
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
        return P42Refuse(@"the balance must not go over zero", error);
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
        BankAccount *t1 = [[BankAccount alloc] initWithLimit:0];
        check(t1 != nil, "a bank account is made");
        check([t1 deposit:5 error:&error], "put money into 5 is done");
        check(fabs(t1.balance - (5)) < 0.005, "balance is 5");
        BankAccount *t2 = [[BankAccount alloc] initWithLimit:0];
        check(t2 != nil, "a bank account is made");
        check(![t2 deposit:0 error:&error], "put money into 0 is refused");
        check(fabs(t2.balance - (0)) < 0.005, "balance is 0");
        BankAccount *t3 = [[BankAccount alloc] initWithLimit:0];
        check(t3 != nil, "a bank account is made");
        check(![t3 deposit:50001 error:&error], "put money into 50001 is refused");
        check(fabs(t3.balance - (0)) < 0.005, "balance is 0");
        BankAccount *t4 = [[BankAccount alloc] initWithLimit:0];
        check(t4 != nil, "a bank account is made");
        check([t4 deposit:5 error:&error], "put money into 5 is done");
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
        CreditCard *t7 = [[CreditCard alloc] initWithLimit:-100];
        check(t7 != nil, "a credit card is made");
        check([t7 cashWithdrawal:40 error:&error], "cash withdrawal 40 is done");
        check(fabs(t7.balance - (-40)) < 0.005, "balance is -40");
        check([t7 paymentWithdrawal:40 error:&error], "payment withdrawal 40 is done");
        check(fabs(t7.balance - (-80)) < 0.005, "balance is -80");
        check(![t7 withdrawal:40 error:&error], "take money out of 40 is refused");
        check(fabs(t7.balance - (-80)) < 0.005, "balance is -80");
        check([t7 deposit:40 error:&error], "put money into 40 is done");
        check(fabs(t7.balance - (-40)) < 0.005, "balance is -40");
        check(![t7 cashWithdrawal:70 error:&error], "cash withdrawal 70 is refused");
        check(fabs(t7.balance - (-40)) < 0.005, "balance is -40");
        check(![t7 paymentWithdrawal:70 error:&error], "payment withdrawal 70 is refused");
        check(fabs(t7.balance - (-40)) < 0.005, "balance is -40");
        check(![t7 withdrawal:70 error:&error], "take money out of 70 is refused");
        check(fabs(t7.balance - (-40)) < 0.005, "balance is -40");
        check(![t7 deposit:70 error:&error], "put money into 70 is refused");
        check(fabs(t7.balance - (-40)) < 0.005, "balance is -40");
        check(![t7 cashWithdrawal:0 error:&error], "cash withdrawal 0 is refused");
        check(fabs(t7.balance - (-40)) < 0.005, "balance is -40");
        check(![t7 paymentWithdrawal:0 error:&error], "payment withdrawal 0 is refused");
        check(fabs(t7.balance - (-40)) < 0.005, "balance is -40");
        check(![t7 withdrawal:0 error:&error], "take money out of 0 is refused");
        check(fabs(t7.balance - (-40)) < 0.005, "balance is -40");
        check(![t7 deposit:0 error:&error], "put money into 0 is refused");
        check(fabs(t7.balance - (-40)) < 0.005, "balance is -40");
        check([t7 cashWithdrawal:25 error:&error], "cash withdrawal 25 is done");
        check(fabs(t7.balance - (-65)) < 0.005, "balance is -65");
        check([t7 paymentWithdrawal:25 error:&error], "payment withdrawal 25 is done");
        check(fabs(t7.balance - (-90)) < 0.005, "balance is -90");
        check(![t7 withdrawal:25 error:&error], "take money out of 25 is refused");
        check(fabs(t7.balance - (-90)) < 0.005, "balance is -90");
        check([t7 deposit:25 error:&error], "put money into 25 is done");
        check(fabs(t7.balance - (-65)) < 0.005, "balance is -65");
        check(![t7 cashWithdrawal:150.5 error:&error], "cash withdrawal 150.5 is refused");
        check(fabs(t7.balance - (-65)) < 0.005, "balance is -65");
        check(![t7 paymentWithdrawal:150.5 error:&error], "payment withdrawal 150.5 is refused");
        check(fabs(t7.balance - (-65)) < 0.005, "balance is -65");
        check(![t7 withdrawal:150.5 error:&error], "take money out of 150.5 is refused");
        check(fabs(t7.balance - (-65)) < 0.005, "balance is -65");
        check(![t7 deposit:150.5 error:&error], "put money into 150.5 is refused");
        check(fabs(t7.balance - (-65)) < 0.005, "balance is -65");
    }
    if (fails == 0) {
        printf("PASS objc: %d checks\n", checks);
    } else {
        printf("FAIL objc: %d of %d checks failed\n", fails, checks);
    }
    return fails;
}
