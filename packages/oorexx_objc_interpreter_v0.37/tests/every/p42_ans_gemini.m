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

// Deposit money into a bank account.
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

// Withdraw money from a bank account.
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

// Transfer money from a bank account.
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

@interface FixedTermDeposit : BankAccount
@property (nonatomic, strong) id withdrawalDate;
@property (nonatomic) double earlyWithdrawalFee;
- (instancetype)initWithOverdraftLimit:(double)overdraftLimit withdrawalDate:(id)withdrawalDate;
- (BOOL)withdrawal:(double)amount error:(NSError **)error;
@end

@implementation FixedTermDeposit

- (instancetype)initWithOverdraftLimit:(double)overdraftLimit withdrawalDate:(id)withdrawalDate {
    self = [super initWithOverdraftLimit:overdraftLimit];
    if (self) {
        _withdrawalDate = withdrawalDate;
        _earlyWithdrawalFee = 25;
    }
    return self;
}

// Withdraw money from a fixed term deposit.
- (BOOL)withdrawal:(double)amount error:(NSError **)error {
    if (amount <= 0) {
        return P42Refuse(@"an amount must be more than zero", error);
    }
    if (amount < 0 || amount > 50000) {
        return P42Refuse(@"the amount must be from 0 to 50000", error);
    }
    if (self.balance - (amount + self.earlyWithdrawalFee) < -1000000) {
        return P42Refuse(@"the balance must be from -1000000 to 1000000", error);
    }
    if (self.balance - (amount + self.earlyWithdrawalFee) < self.overdraftLimit) {
        return P42Refuse(@"the balance must not go under the overdraft limit", error);
    }
    if (![[BankAccount bankprofits] deposit:self.earlyWithdrawalFee error:error]) {
        return NO;
    }
    self.balance = self.balance - amount;
    self.balance = self.balance - self.earlyWithdrawalFee;
    return YES;
}

@end

@interface CreditCard : BankAccount
@property (nonatomic) double cashLimit;
@property (nonatomic) double paymentLimit;
- (instancetype)initWithOverdraftLimit:(double)overdraftLimit;
- (BOOL)cashWithdrawal:(double)amount error:(NSError **)error;
- (BOOL)paymentWithdrawal:(double)amount error:(NSError **)error;
- (BOOL)withdrawal:(double)amount error:(NSError **)error;
- (BOOL)transfer:(double)amount error:(NSError **)error;
- (BOOL)deposit:(double)amount error:(NSError **)error;
@end

@implementation CreditCard

- (instancetype)initWithOverdraftLimit:(double)overdraftLimit {
    self = [super initWithOverdraftLimit:overdraftLimit];
    if (self) {
        _cashLimit = 500;
        _paymentLimit = 2000;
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
    if (self.balance - amount < self.overdraftLimit) {
        return P42Refuse(@"the balance must not go under the overdraft limit", error);
    }
    self.balance = self.balance - amount;
    return YES;
}

// Withdraw money from a credit card.
- (BOOL)withdrawal:(double)amount error:(NSError **)error {
    if (YES) {
        return P42Refuse(@"a credit card does not permit withdrawals", error);
    }
}

// Transfer money from a credit card.
- (BOOL)transfer:(double)amount error:(NSError **)error {
    if (YES) {
        return P42Refuse(@"a credit card does not permit transfers", error);
    }
}

// Deposit money into a credit card.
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
        check([t1 deposit:40 error:&error], "deposit money into 40 is done");
        check(fabs(t1.balance - (40)) < 0.005, "balance is 40");
        check([t1 withdrawal:40 error:&error], "withdraw money from 40 is done");
        check(fabs(t1.balance - (0)) < 0.005, "balance is 0");
        before = [BankAccount bankprofits].balance;
        check([t1 transfer:40 error:&error], "transfer money from 40 is done");
        check(fabs([BankAccount bankprofits].balance - before - (0.30)) < 0.005, "balance of bankprofits went up by 0.30");
        check(fabs(t1.balance - (-40.30)) < 0.005, "balance is -40.30");
        check([t1 deposit:70 error:&error], "deposit money into 70 is done");
        check(fabs(t1.balance - (29.70)) < 0.005, "balance is 29.70");
        check([t1 withdrawal:70 error:&error], "withdraw money from 70 is done");
        check(fabs(t1.balance - (-40.30)) < 0.005, "balance is -40.30");
        before = [BankAccount bankprofits].balance;
        check(![t1 transfer:70 error:&error], "transfer money from 70 is refused");
        check(fabs([BankAccount bankprofits].balance - before - (0)) < 0.005, "balance of bankprofits went up by 0");
        check(fabs(t1.balance - (-40.30)) < 0.005, "balance is -40.30");
        check(![t1 deposit:0 error:&error], "deposit money into 0 is refused");
        check(fabs(t1.balance - (-40.30)) < 0.005, "balance is -40.30");
        check(![t1 withdrawal:0 error:&error], "withdraw money from 0 is refused");
        check(fabs(t1.balance - (-40.30)) < 0.005, "balance is -40.30");
        before = [BankAccount bankprofits].balance;
        check(![t1 transfer:0 error:&error], "transfer money from 0 is refused");
        check(fabs([BankAccount bankprofits].balance - before - (0)) < 0.005, "balance of bankprofits went up by 0");
        check(fabs(t1.balance - (-40.30)) < 0.005, "balance is -40.30");
        check([t1 deposit:25 error:&error], "deposit money into 25 is done");
        check(fabs(t1.balance - (-15.30)) < 0.005, "balance is -15.30");
        check([t1 withdrawal:25 error:&error], "withdraw money from 25 is done");
        check(fabs(t1.balance - (-40.30)) < 0.005, "balance is -40.30");
        before = [BankAccount bankprofits].balance;
        check([t1 transfer:25 error:&error], "transfer money from 25 is done");
        check(fabs([BankAccount bankprofits].balance - before - (0.30)) < 0.005, "balance of bankprofits went up by 0.30");
        check(fabs(t1.balance - (-65.60)) < 0.005, "balance is -65.60");
        check([t1 deposit:150.5 error:&error], "deposit money into 150.5 is done");
        check(fabs(t1.balance - (84.90)) < 0.005, "balance is 84.90");
        check([t1 withdrawal:150.5 error:&error], "withdraw money from 150.5 is done");
        check(fabs(t1.balance - (-65.60)) < 0.005, "balance is -65.60");
        before = [BankAccount bankprofits].balance;
        check(![t1 transfer:150.5 error:&error], "transfer money from 150.5 is refused");
        check(fabs([BankAccount bankprofits].balance - before - (0)) < 0.005, "balance of bankprofits went up by 0");
        check(fabs(t1.balance - (-65.60)) < 0.005, "balance is -65.60");
        FixedTermDeposit *t2 = [[FixedTermDeposit alloc] initWithOverdraftLimit:-100 withdrawalDate:@"x"];
        check(t2 != nil, "a fixed term deposit is made");
        before = [BankAccount bankprofits].balance;
        check([t2 withdrawal:40 error:&error], "withdraw money from 40 is done");
        check(fabs([BankAccount bankprofits].balance - before - (25)) < 0.005, "balance of bankprofits went up by 25");
        check(fabs(t2.balance - (-65)) < 0.005, "balance is -65");
        check([t2 deposit:40 error:&error], "deposit money into 40 is done");
        check(fabs(t2.balance - (-25)) < 0.005, "balance is -25");
        before = [BankAccount bankprofits].balance;
        check([t2 transfer:40 error:&error], "transfer money from 40 is done");
        check(fabs([BankAccount bankprofits].balance - before - (0.30)) < 0.005, "balance of bankprofits went up by 0.30");
        check(fabs(t2.balance - (-65.30)) < 0.005, "balance is -65.30");
        before = [BankAccount bankprofits].balance;
        check(![t2 withdrawal:70 error:&error], "withdraw money from 70 is refused");
        check(fabs([BankAccount bankprofits].balance - before - (0)) < 0.005, "balance of bankprofits went up by 0");
        check(fabs(t2.balance - (-65.30)) < 0.005, "balance is -65.30");
        check([t2 deposit:70 error:&error], "deposit money into 70 is done");
        check(fabs(t2.balance - (4.70)) < 0.005, "balance is 4.70");
        before = [BankAccount bankprofits].balance;
        check([t2 transfer:70 error:&error], "transfer money from 70 is done");
        check(fabs([BankAccount bankprofits].balance - before - (0.30)) < 0.005, "balance of bankprofits went up by 0.30");
        check(fabs(t2.balance - (-65.60)) < 0.005, "balance is -65.60");
        before = [BankAccount bankprofits].balance;
        check(![t2 withdrawal:0 error:&error], "withdraw money from 0 is refused");
        check(fabs([BankAccount bankprofits].balance - before - (0)) < 0.005, "balance of bankprofits went up by 0");
        check(fabs(t2.balance - (-65.60)) < 0.005, "balance is -65.60");
        check(![t2 deposit:0 error:&error], "deposit money into 0 is refused");
        check(fabs(t2.balance - (-65.60)) < 0.005, "balance is -65.60");
        before = [BankAccount bankprofits].balance;
        check(![t2 transfer:0 error:&error], "transfer money from 0 is refused");
        check(fabs([BankAccount bankprofits].balance - before - (0)) < 0.005, "balance of bankprofits went up by 0");
        check(fabs(t2.balance - (-65.60)) < 0.005, "balance is -65.60");
        before = [BankAccount bankprofits].balance;
        check(![t2 withdrawal:25 error:&error], "withdraw money from 25 is refused");
        check(fabs([BankAccount bankprofits].balance - before - (0)) < 0.005, "balance of bankprofits went up by 0");
        check(fabs(t2.balance - (-65.60)) < 0.005, "balance is -65.60");
        check([t2 deposit:25 error:&error], "deposit money into 25 is done");
        check(fabs(t2.balance - (-40.60)) < 0.005, "balance is -40.60");
        before = [BankAccount bankprofits].balance;
        check([t2 transfer:25 error:&error], "transfer money from 25 is done");
        check(fabs([BankAccount bankprofits].balance - before - (0.30)) < 0.005, "balance of bankprofits went up by 0.30");
        check(fabs(t2.balance - (-65.90)) < 0.005, "balance is -65.90");
        before = [BankAccount bankprofits].balance;
        check(![t2 withdrawal:150.5 error:&error], "withdraw money from 150.5 is refused");
        check(fabs([BankAccount bankprofits].balance - before - (0)) < 0.005, "balance of bankprofits went up by 0");
        check(fabs(t2.balance - (-65.90)) < 0.005, "balance is -65.90");
        check([t2 deposit:150.5 error:&error], "deposit money into 150.5 is done");
        check(fabs(t2.balance - (84.60)) < 0.005, "balance is 84.60");
        before = [BankAccount bankprofits].balance;
        check([t2 transfer:150.5 error:&error], "transfer money from 150.5 is done");
        check(fabs([BankAccount bankprofits].balance - before - (1.66)) < 0.005, "balance of bankprofits went up by 1.66");
        check(fabs(t2.balance - (-67.56)) < 0.005, "balance is -67.56");
        CreditCard *t3 = [[CreditCard alloc] initWithOverdraftLimit:-100];
        check(t3 != nil, "a credit card is made");
        check([t3 cashWithdrawal:40 error:&error], "cash withdrawal 40 is done");
        check(fabs(t3.balance - (-40)) < 0.005, "balance is -40");
        check([t3 paymentWithdrawal:40 error:&error], "payment withdrawal 40 is done");
        check(fabs(t3.balance - (-80)) < 0.005, "balance is -80");
        check(![t3 withdrawal:40 error:&error], "withdraw money from 40 is refused");
        check(fabs(t3.balance - (-80)) < 0.005, "balance is -80");
        check(![t3 transfer:40 error:&error], "transfer money from 40 is refused");
        check(fabs(t3.balance - (-80)) < 0.005, "balance is -80");
        check([t3 deposit:40 error:&error], "deposit money into 40 is done");
        check(fabs(t3.balance - (-40)) < 0.005, "balance is -40");
        check(![t3 cashWithdrawal:70 error:&error], "cash withdrawal 70 is refused");
        check(fabs(t3.balance - (-40)) < 0.005, "balance is -40");
        check(![t3 paymentWithdrawal:70 error:&error], "payment withdrawal 70 is refused");
        check(fabs(t3.balance - (-40)) < 0.005, "balance is -40");
        check(![t3 withdrawal:70 error:&error], "withdraw money from 70 is refused");
        check(fabs(t3.balance - (-40)) < 0.005, "balance is -40");
        check(![t3 transfer:70 error:&error], "transfer money from 70 is refused");
        check(fabs(t3.balance - (-40)) < 0.005, "balance is -40");
        check(![t3 deposit:70 error:&error], "deposit money into 70 is refused");
        check(fabs(t3.balance - (-40)) < 0.005, "balance is -40");
        check(![t3 cashWithdrawal:0 error:&error], "cash withdrawal 0 is refused");
        check(fabs(t3.balance - (-40)) < 0.005, "balance is -40");
        check(![t3 paymentWithdrawal:0 error:&error], "payment withdrawal 0 is refused");
        check(fabs(t3.balance - (-40)) < 0.005, "balance is -40");
        check(![t3 withdrawal:0 error:&error], "withdraw money from 0 is refused");
        check(fabs(t3.balance - (-40)) < 0.005, "balance is -40");
        check(![t3 transfer:0 error:&error], "transfer money from 0 is refused");
        check(fabs(t3.balance - (-40)) < 0.005, "balance is -40");
        check(![t3 deposit:0 error:&error], "deposit money into 0 is refused");
        check(fabs(t3.balance - (-40)) < 0.005, "balance is -40");
        check([t3 cashWithdrawal:25 error:&error], "cash withdrawal 25 is done");
        check(fabs(t3.balance - (-65)) < 0.005, "balance is -65");
        check([t3 paymentWithdrawal:25 error:&error], "payment withdrawal 25 is done");
        check(fabs(t3.balance - (-90)) < 0.005, "balance is -90");
        check(![t3 withdrawal:25 error:&error], "withdraw money from 25 is refused");
        check(fabs(t3.balance - (-90)) < 0.005, "balance is -90");
        check(![t3 transfer:25 error:&error], "transfer money from 25 is refused");
        check(fabs(t3.balance - (-90)) < 0.005, "balance is -90");
        check([t3 deposit:25 error:&error], "deposit money into 25 is done");
        check(fabs(t3.balance - (-65)) < 0.005, "balance is -65");
        check(![t3 cashWithdrawal:150.5 error:&error], "cash withdrawal 150.5 is refused");
        check(fabs(t3.balance - (-65)) < 0.005, "balance is -65");
        check(![t3 paymentWithdrawal:150.5 error:&error], "payment withdrawal 150.5 is refused");
        check(fabs(t3.balance - (-65)) < 0.005, "balance is -65");
        check(![t3 withdrawal:150.5 error:&error], "withdraw money from 150.5 is refused");
        check(fabs(t3.balance - (-65)) < 0.005, "balance is -65");
        check(![t3 transfer:150.5 error:&error], "transfer money from 150.5 is refused");
        check(fabs(t3.balance - (-65)) < 0.005, "balance is -65");
        check(![t3 deposit:150.5 error:&error], "deposit money into 150.5 is refused");
        check(fabs(t3.balance - (-65)) < 0.005, "balance is -65");
    }
    if (fails == 0) {
        printf("PASS objc: %d checks\n", checks);
    } else {
        printf("FAIL objc: %d of %d checks failed\n", fails, checks);
    }
    return fails;
}
