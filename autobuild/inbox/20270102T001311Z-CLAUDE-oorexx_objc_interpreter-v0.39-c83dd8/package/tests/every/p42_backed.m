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

@interface LineOfCredit : NSObject
@property (nonatomic) double creditLimit;
- (instancetype)initWithCreditLimit:(double)creditLimit;
@end

@implementation LineOfCredit

- (instancetype)initWithCreditLimit:(double)creditLimit {
    self = [super init];
    if (self) {
        if (creditLimit < -1000000 || creditLimit > 0) {
            return nil;   // the credit limit must be from -1000000 to 0
        }
        _creditLimit = creditLimit;
    }
    return self;
}

@end

@interface BankAccount : NSObject
@property (nonatomic) double balance;
@property (nonatomic) double overdraftLimit;
- (instancetype)initWithOverdraftLimit:(double)overdraftLimit;
- (BOOL)deposit:(double)amount error:(NSError **)error;
- (BOOL)withdrawal:(double)amount error:(NSError **)error;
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

@end

@interface CreditCard : BankAccount
@property (nonatomic, strong) LineOfCredit *lineOfCredit;
- (instancetype)initWithOverdraftLimit:(double)overdraftLimit lineOfCredit:(LineOfCredit *)lineOfCredit;
- (BOOL)deposit:(double)amount error:(NSError **)error;
- (BOOL)withdrawal:(double)amount error:(NSError **)error;
@end

@implementation CreditCard

- (instancetype)initWithOverdraftLimit:(double)overdraftLimit lineOfCredit:(LineOfCredit *)lineOfCredit {
    self = [super initWithOverdraftLimit:overdraftLimit];
    if (self) {
        if (lineOfCredit == nil) {
            return nil;   // a credit card is backed by a line of credit
        }
        _lineOfCredit = lineOfCredit;
    }
    return self;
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

// Take money out of a credit card.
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
    if (self.balance - amount < self.lineOfCredit.creditLimit) {
        return P42Refuse(@"the balance must not go under the credit limit of the line of credit", error);
    }
    if (self.balance - amount < self.overdraftLimit) {
        return P42Refuse(@"the balance must not go under the overdraft limit", error);
    }
    self.balance = self.balance - amount;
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
        BankAccount *t1 = [[BankAccount alloc] initWithOverdraftLimit:0];
        check(t1 != nil, "a bank account is made");
        check([t1 deposit:5 error:&error], "pay money into 5 is done");
        check(fabs(t1.balance - (5)) < 0.005, "balance is 5");
        BankAccount *t2 = [[BankAccount alloc] initWithOverdraftLimit:0];
        check(t2 != nil, "a bank account is made");
        check(![t2 deposit:0 error:&error], "pay money into 0 is refused");
        check(fabs(t2.balance - (0)) < 0.005, "balance is 0");
        BankAccount *t3 = [[BankAccount alloc] initWithOverdraftLimit:0];
        check(t3 != nil, "a bank account is made");
        check(![t3 deposit:50001 error:&error], "pay money into 50001 is refused");
        check(fabs(t3.balance - (0)) < 0.005, "balance is 0");
        BankAccount *t4 = [[BankAccount alloc] initWithOverdraftLimit:0];
        check(t4 != nil, "a bank account is made");
        check([t4 deposit:5 error:&error], "pay money into 5 is done");
        check([t4 withdrawal:3 error:&error], "take money out of 3 is done");
        check(fabs(t4.balance - (2)) < 0.005, "balance is 2");
        check(![t4 withdrawal:15 error:&error], "take money out of 15 is refused");
        check(fabs(t4.balance - (2)) < 0.005, "balance is 2");
        BankAccount *t5 = [[BankAccount alloc] initWithOverdraftLimit:0];
        check(t5 != nil, "a bank account is made");
        check(![t5 withdrawal:0 error:&error], "take money out of 0 is refused");
        check(fabs(t5.balance - (0)) < 0.005, "balance is 0");
        BankAccount *t6 = [[BankAccount alloc] initWithOverdraftLimit:0];
        check(t6 != nil, "a bank account is made");
        check(![t6 withdrawal:50001 error:&error], "take money out of 50001 is refused");
        check(fabs(t6.balance - (0)) < 0.005, "balance is 0");
        CreditCard *t7 = [[CreditCard alloc] initWithOverdraftLimit:-100 lineOfCredit:[[LineOfCredit alloc] initWithCreditLimit:-60]];
        check(t7 != nil, "a credit card is made");
        check(![t7 deposit:40 error:&error], "pay money into 40 is refused");
        check(fabs(t7.balance - (0)) < 0.005, "balance is 0");
        check([t7 withdrawal:40 error:&error], "take money out of 40 is done");
        check(fabs(t7.balance - (-40)) < 0.005, "balance is -40");
        check(![t7 deposit:70 error:&error], "pay money into 70 is refused");
        check(fabs(t7.balance - (-40)) < 0.005, "balance is -40");
        check(![t7 withdrawal:70 error:&error], "take money out of 70 is refused");
        check(fabs(t7.balance - (-40)) < 0.005, "balance is -40");
        check(![t7 deposit:0 error:&error], "pay money into 0 is refused");
        check(fabs(t7.balance - (-40)) < 0.005, "balance is -40");
        check(![t7 withdrawal:0 error:&error], "take money out of 0 is refused");
        check(fabs(t7.balance - (-40)) < 0.005, "balance is -40");
        check([t7 deposit:25 error:&error], "pay money into 25 is done");
        check(fabs(t7.balance - (-15)) < 0.005, "balance is -15");
        check([t7 withdrawal:25 error:&error], "take money out of 25 is done");
        check(fabs(t7.balance - (-40)) < 0.005, "balance is -40");
        check(![t7 deposit:150.5 error:&error], "pay money into 150.5 is refused");
        check(fabs(t7.balance - (-40)) < 0.005, "balance is -40");
        check(![t7 withdrawal:150.5 error:&error], "take money out of 150.5 is refused");
        check(fabs(t7.balance - (-40)) < 0.005, "balance is -40");
    }
    if (fails == 0) {
        printf("PASS objc: %d checks\n", checks);
    } else {
        printf("FAIL objc: %d of %d checks failed\n", fails, checks);
    }
    return fails;
}
