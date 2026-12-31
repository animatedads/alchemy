// Package shop. Derived from Plan42 statements. Change the statements, not this file.
// Objective-C in Apple's style: properties, initializers that may answer nil,
// actions that answer BOOL and give their reason through NSError **.
#import <Foundation/Foundation.h>
#include <math.h>

static NSString *const P42ErrorDomain = @"shop";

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

@interface Voucher : NSObject
@property (nonatomic) double valueLeft;
@property (nonatomic) double endDate;
- (instancetype)initWithEndDate:(double)endDate;
- (BOOL)load:(double)spend error:(NSError **)error;
- (BOOL)purchase:(double)spend error:(NSError **)error;
@end

@implementation Voucher

- (instancetype)initWithEndDate:(double)endDate {
    self = [super init];
    if (self) {
        _valueLeft = 50;
        _endDate = endDate;
    }
    return self;
}

// Load a voucher.
- (BOOL)load:(double)spend error:(NSError **)error {
    if (spend < 0 || spend > 500) {
        return P42Refuse(@"the spend must be from 0 to 500", error);
    }
    if (self.valueLeft + spend > 500) {
        return P42Refuse(@"the value left must be from 0 to 500", error);
    }
    self.valueLeft = self.valueLeft + spend;
    return YES;
}

// Spend from a voucher.
- (BOOL)purchase:(double)spend error:(NSError **)error {
    if (spend < 0 || spend > 500) {
        return P42Refuse(@"the spend must be from 0 to 500", error);
    }
    if (self.valueLeft - spend < 0) {
        return P42Refuse(@"the value left must be from 0 to 500", error);
    }
    self.valueLeft = self.valueLeft - spend;
    return YES;
}

@end

@interface LateVoucher : Voucher
@property (nonatomic) double charge;
- (instancetype)initWithEndDate:(double)endDate;
- (BOOL)purchase:(double)spend today:(double)today error:(NSError **)error;
@end

@implementation LateVoucher

- (instancetype)initWithEndDate:(double)endDate {
    self = [super initWithEndDate:endDate];
    if (self) {
        _charge = 3;
    }
    return self;
}

// Spend from a late voucher.
- (BOOL)purchase:(double)spend today:(double)today error:(NSError **)error {
    double due = today < self.endDate ? self.charge : 0;
    if (spend < 0 || spend > 500) {
        return P42Refuse(@"the spend must be from 0 to 500", error);
    }
    if (self.valueLeft - (spend + due) < 0) {
        return P42Refuse(@"the value left must be from 0 to 500", error);
    }
    self.valueLeft = self.valueLeft - spend;
    self.valueLeft = self.valueLeft - due;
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
        Voucher *t1 = [[Voucher alloc] initWithEndDate:0];
        check(t1 != nil, "a voucher is made");
        check([t1 load:5 error:&error], "load 5 is done");
        check(fabs(t1.valueLeft - (55)) < 0.005, "value left is 55");
        Voucher *t2 = [[Voucher alloc] initWithEndDate:0];
        check(t2 != nil, "a voucher is made");
        check(![t2 load:501 error:&error], "load 501 is refused");
        check(fabs(t2.valueLeft - (50)) < 0.005, "value left is 50");
        Voucher *t3 = [[Voucher alloc] initWithEndDate:0];
        check(t3 != nil, "a voucher is made");
        check([t3 load:5 error:&error], "load 5 is done");
        check([t3 purchase:3 error:&error], "spend from 3 is done");
        check(fabs(t3.valueLeft - (52)) < 0.005, "value left is 52");
        Voucher *t4 = [[Voucher alloc] initWithEndDate:0];
        check(t4 != nil, "a voucher is made");
        check(![t4 purchase:501 error:&error], "spend from 501 is refused");
        check(fabs(t4.valueLeft - (50)) < 0.005, "value left is 50");
        LateVoucher *t5 = [[LateVoucher alloc] initWithEndDate:20270701];
        check(t5 != nil, "a late voucher is made");
        check([t5 purchase:40 today:20270630 error:&error], "spend from 40 is done");
        check(fabs(t5.valueLeft - (7)) < 0.005, "value left is 7");
        check([t5 load:40 error:&error], "load 40 is done");
        check(fabs(t5.valueLeft - (47)) < 0.005, "value left is 47");
        check(![t5 purchase:70 today:20270630 error:&error], "spend from 70 is refused");
        check(fabs(t5.valueLeft - (47)) < 0.005, "value left is 47");
        check([t5 load:70 error:&error], "load 70 is done");
        check(fabs(t5.valueLeft - (117)) < 0.005, "value left is 117");
        check([t5 purchase:0 today:20270701 error:&error], "spend from 0 is done");
        check(fabs(t5.valueLeft - (117)) < 0.005, "value left is 117");
        check([t5 load:0 error:&error], "load 0 is done");
        check(fabs(t5.valueLeft - (117)) < 0.005, "value left is 117");
        check([t5 purchase:25 today:20270701 error:&error], "spend from 25 is done");
        check(fabs(t5.valueLeft - (92)) < 0.005, "value left is 92");
        check([t5 load:25 error:&error], "load 25 is done");
        check(fabs(t5.valueLeft - (117)) < 0.005, "value left is 117");
        check(![t5 purchase:150.5 today:20270701 error:&error], "spend from 150.5 is refused");
        check(fabs(t5.valueLeft - (117)) < 0.005, "value left is 117");
        check([t5 load:150.5 error:&error], "load 150.5 is done");
        check(fabs(t5.valueLeft - (267.5)) < 0.005, "value left is 267.5");
    }
    if (fails == 0) {
        printf("PASS objc: %d checks\n", checks);
    } else {
        printf("FAIL objc: %d of %d checks failed\n", fails, checks);
    }
    return fails;
}
