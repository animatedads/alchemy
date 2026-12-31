// Package firm. Derived from Plan42 statements. Change the statements, not this file.
// Objective-C in Apple's style: properties, initializers that may answer nil,
// actions that answer BOOL and give their reason through NSError **.
#import <Foundation/Foundation.h>
#include <math.h>

static NSString *const P42ErrorDomain = @"firm";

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

@interface Company : NSObject
@property (nonatomic) double creditLine;
- (instancetype)initWithCreditLine:(double)creditLine;
@end

@implementation Company

- (instancetype)initWithCreditLine:(double)creditLine {
    self = [super init];
    if (self) {
        if (creditLine < -5000 || creditLine > 0) {
            return nil;   // the credit line must be from -5000 to 0
        }
        _creditLine = creditLine;
    }
    return self;
}

@end

@interface Till : NSObject
@property (nonatomic) double cash;
@property (nonatomic, strong) Company *company;
- (instancetype)initWithCompany:(Company *)company;
- (BOOL)takeIn:(double)sum error:(NSError **)error;
- (BOOL)payout:(double)sum error:(NSError **)error;
@end

@implementation Till

- (instancetype)initWithCompany:(Company *)company {
    self = [super init];
    if (self) {
        _cash = 0;
        if (company == nil) {
            return nil;   // a till is backed by a company
        }
        _company = company;
    }
    return self;
}

// Put money into a till.
- (BOOL)takeIn:(double)sum error:(NSError **)error {
    if (sum < 0 || sum > 4000) {
        return P42Refuse(@"the sum must be from 0 to 4000", error);
    }
    if (self.cash + sum > 9000) {
        return P42Refuse(@"the cash must be from -9000 to 9000", error);
    }
    self.cash = self.cash + sum;
    return YES;
}

// Take money from a till.
- (BOOL)payout:(double)sum error:(NSError **)error {
    if (sum < 0 || sum > 4000) {
        return P42Refuse(@"the sum must be from 0 to 4000", error);
    }
    if (self.cash - sum < -9000) {
        return P42Refuse(@"the cash must be from -9000 to 9000", error);
    }
    if (self.cash - sum < self.company.creditLine) {
        return P42Refuse(@"the cash must not go under the credit line of the company", error);
    }
    self.cash = self.cash - sum;
    return YES;
}

@end

@interface NightTill : Till
- (instancetype)initWithCompany:(Company *)company;
- (BOOL)takeIn:(double)sum error:(NSError **)error;
- (BOOL)payout:(double)sum error:(NSError **)error;
@end

@implementation NightTill

- (instancetype)initWithCompany:(Company *)company {
    self = [super initWithCompany:company];
    if (self) {
    }
    return self;
}

// Put money into a night till.
- (BOOL)takeIn:(double)sum error:(NSError **)error {
    if (sum < 0 || sum > 4000) {
        return P42Refuse(@"the sum must be from 0 to 4000", error);
    }
    if (self.cash + sum > 9000) {
        return P42Refuse(@"the cash must be from -9000 to 9000", error);
    }
    if (self.cash + sum > 100) {
        return P42Refuse(@"the cash must not go over 100", error);
    }
    self.cash = self.cash + sum;
    return YES;
}

// Take money from a night till.
- (BOOL)payout:(double)sum error:(NSError **)error {
    if (sum < 0 || sum > 4000) {
        return P42Refuse(@"the sum must be from 0 to 4000", error);
    }
    if (self.cash - sum < -9000) {
        return P42Refuse(@"the cash must be from -9000 to 9000", error);
    }
    if (self.cash - sum < self.company.creditLine) {
        return P42Refuse(@"the cash must not go under the credit line of the company", error);
    }
    self.cash = self.cash - sum;
    return YES;
}

@end

@interface LockedTill : NightTill
- (instancetype)initWithCompany:(Company *)company;
- (BOOL)payout:(double)sum error:(NSError **)error;
@end

@implementation LockedTill

- (instancetype)initWithCompany:(Company *)company {
    self = [super initWithCompany:company];
    if (self) {
    }
    return self;
}

// Take money from a locked till.
- (BOOL)payout:(double)sum error:(NSError **)error {
    if (YES) {
        return P42Refuse(@"a locked till does not permit payouts", error);
    }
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
        Till *t1 = [[Till alloc] initWithCompany:[[Company alloc] initWithCreditLine:0]];
        check(t1 != nil, "a till is made");
        check([t1 takeIn:5 error:&error], "put money into 5 is done");
        check(fabs(t1.cash - (5)) < 0.005, "cash is 5");
        Till *t2 = [[Till alloc] initWithCompany:[[Company alloc] initWithCreditLine:0]];
        check(t2 != nil, "a till is made");
        check(![t2 takeIn:4001 error:&error], "put money into 4001 is refused");
        check(fabs(t2.cash - (0)) < 0.005, "cash is 0");
        Till *t3 = [[Till alloc] initWithCompany:[[Company alloc] initWithCreditLine:0]];
        check(t3 != nil, "a till is made");
        check([t3 takeIn:5 error:&error], "put money into 5 is done");
        check([t3 payout:3 error:&error], "take money from 3 is done");
        check(fabs(t3.cash - (2)) < 0.005, "cash is 2");
        check(![t3 payout:15 error:&error], "take money from 15 is refused");
        check(fabs(t3.cash - (2)) < 0.005, "cash is 2");
        Till *t4 = [[Till alloc] initWithCompany:[[Company alloc] initWithCreditLine:0]];
        check(t4 != nil, "a till is made");
        check(![t4 payout:4001 error:&error], "take money from 4001 is refused");
        check(fabs(t4.cash - (0)) < 0.005, "cash is 0");
        NightTill *t5 = [[NightTill alloc] initWithCompany:[[Company alloc] initWithCreditLine:-60]];
        check(t5 != nil, "a night till is made");
        check([t5 takeIn:40 error:&error], "put money into 40 is done");
        check(fabs(t5.cash - (40)) < 0.005, "cash is 40");
        check([t5 payout:40 error:&error], "take money from 40 is done");
        check(fabs(t5.cash - (0)) < 0.005, "cash is 0");
        check([t5 takeIn:70 error:&error], "put money into 70 is done");
        check(fabs(t5.cash - (70)) < 0.005, "cash is 70");
        check([t5 payout:70 error:&error], "take money from 70 is done");
        check(fabs(t5.cash - (0)) < 0.005, "cash is 0");
        check([t5 takeIn:0 error:&error], "put money into 0 is done");
        check(fabs(t5.cash - (0)) < 0.005, "cash is 0");
        check([t5 payout:0 error:&error], "take money from 0 is done");
        check(fabs(t5.cash - (0)) < 0.005, "cash is 0");
        check([t5 takeIn:25 error:&error], "put money into 25 is done");
        check(fabs(t5.cash - (25)) < 0.005, "cash is 25");
        check([t5 payout:25 error:&error], "take money from 25 is done");
        check(fabs(t5.cash - (0)) < 0.005, "cash is 0");
        check(![t5 takeIn:150.5 error:&error], "put money into 150.5 is refused");
        check(fabs(t5.cash - (0)) < 0.005, "cash is 0");
        check(![t5 payout:150.5 error:&error], "take money from 150.5 is refused");
        check(fabs(t5.cash - (0)) < 0.005, "cash is 0");
        LockedTill *t6 = [[LockedTill alloc] initWithCompany:[[Company alloc] initWithCreditLine:-60]];
        check(t6 != nil, "a locked till is made");
        check(![t6 payout:40 error:&error], "take money from 40 is refused");
        check(fabs(t6.cash - (0)) < 0.005, "cash is 0");
        check([t6 takeIn:40 error:&error], "put money into 40 is done");
        check(fabs(t6.cash - (40)) < 0.005, "cash is 40");
        check(![t6 payout:70 error:&error], "take money from 70 is refused");
        check(fabs(t6.cash - (40)) < 0.005, "cash is 40");
        check(![t6 takeIn:70 error:&error], "put money into 70 is refused");
        check(fabs(t6.cash - (40)) < 0.005, "cash is 40");
        check(![t6 payout:0 error:&error], "take money from 0 is refused");
        check(fabs(t6.cash - (40)) < 0.005, "cash is 40");
        check([t6 takeIn:0 error:&error], "put money into 0 is done");
        check(fabs(t6.cash - (40)) < 0.005, "cash is 40");
        check(![t6 payout:25 error:&error], "take money from 25 is refused");
        check(fabs(t6.cash - (40)) < 0.005, "cash is 40");
        check([t6 takeIn:25 error:&error], "put money into 25 is done");
        check(fabs(t6.cash - (65)) < 0.005, "cash is 65");
        check(![t6 payout:150.5 error:&error], "take money from 150.5 is refused");
        check(fabs(t6.cash - (65)) < 0.005, "cash is 65");
        check(![t6 takeIn:150.5 error:&error], "put money into 150.5 is refused");
        check(fabs(t6.cash - (65)) < 0.005, "cash is 65");
    }
    if (fails == 0) {
        printf("PASS objc: %d checks\n", checks);
    } else {
        printf("FAIL objc: %d of %d checks failed\n", fails, checks);
    }
    return fails;
}
