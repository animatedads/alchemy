// Package transit. Derived from Plan42 statements. Change the statements, not this file.
// Objective-C in Apple's style: properties, initializers that may answer nil,
// actions that answer BOOL and give their reason through NSError **.
#import <Foundation/Foundation.h>
#include <math.h>

static NSString *const P42ErrorDomain = @"transit";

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

@interface TravelCard : NSObject
@property (nonatomic) double credit;
- (instancetype)init;
- (BOOL)topUp:(double)fare error:(NSError **)error;
- (BOOL)ride:(double)fare error:(NSError **)error;
+ (TravelCard *)farebox;
@end

@implementation TravelCard

- (instancetype)init {
    self = [super init];
    if (self) {
        _credit = 20;
    }
    return self;
}

// Top up a travel card.
- (BOOL)topUp:(double)fare error:(NSError **)error {
    if (fare <= 0) {
        return P42Refuse(@"a fare must be more than zero", error);
    }
    if (fare < 0 || fare > 100) {
        return P42Refuse(@"the fare must be from 0 to 100", error);
    }
    if (self.credit + fare > 200) {
        return P42Refuse(@"the credit must be from 0 to 200", error);
    }
    self.credit = self.credit + fare;
    return YES;
}

// Pay a fare with a travel card.
- (BOOL)ride:(double)fare error:(NSError **)error {
    double fee = fare >= 2 ? 0.20 + fare * 0 : 0.10 + fare * 0;
    fee = P42Round(fee, 2, NO);
    if (fare <= 0) {
        return P42Refuse(@"a fare must be more than zero", error);
    }
    if (fare < 0 || fare > 100) {
        return P42Refuse(@"the fare must be from 0 to 100", error);
    }
    if (self.credit - (fare + fee) < 0) {
        return P42Refuse(@"the credit must be from 0 to 200", error);
    }
    if (![[TravelCard farebox] topUp:fee error:error]) {
        return NO;
    }
    self.credit = self.credit - fare;
    self.credit = self.credit - fee;
    return YES;
}

// One travel card for everybody: farebox.
+ (TravelCard *)farebox {
    static TravelCard *shared = nil;
    if (shared == nil) {
        shared = [[TravelCard alloc] init];
    }
    return shared;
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
        TravelCard *t1 = [[TravelCard alloc] init];
        check(t1 != nil, "a travel card is made");
        check([t1 topUp:40 error:&error], "top up 40 is done");
        check(fabs(t1.credit - (60)) < 0.005, "credit is 60");
        before = [TravelCard farebox].credit;
        check([t1 ride:40 error:&error], "pay a fare with 40 is done");
        check(fabs([TravelCard farebox].credit - before - (0.20)) < 0.005, "credit of farebox went up by 0.20");
        check(fabs(t1.credit - (19.80)) < 0.005, "credit is 19.80");
        check([t1 topUp:70 error:&error], "top up 70 is done");
        check(fabs(t1.credit - (89.80)) < 0.005, "credit is 89.80");
        before = [TravelCard farebox].credit;
        check([t1 ride:70 error:&error], "pay a fare with 70 is done");
        check(fabs([TravelCard farebox].credit - before - (0.20)) < 0.005, "credit of farebox went up by 0.20");
        check(fabs(t1.credit - (19.60)) < 0.005, "credit is 19.60");
        check(![t1 topUp:0 error:&error], "top up 0 is refused");
        check(fabs(t1.credit - (19.60)) < 0.005, "credit is 19.60");
        before = [TravelCard farebox].credit;
        check(![t1 ride:0 error:&error], "pay a fare with 0 is refused");
        check(fabs([TravelCard farebox].credit - before - (0)) < 0.005, "credit of farebox went up by 0");
        check(fabs(t1.credit - (19.60)) < 0.005, "credit is 19.60");
        check([t1 topUp:25 error:&error], "top up 25 is done");
        check(fabs(t1.credit - (44.60)) < 0.005, "credit is 44.60");
        before = [TravelCard farebox].credit;
        check([t1 ride:25 error:&error], "pay a fare with 25 is done");
        check(fabs([TravelCard farebox].credit - before - (0.20)) < 0.005, "credit of farebox went up by 0.20");
        check(fabs(t1.credit - (19.40)) < 0.005, "credit is 19.40");
        check(![t1 topUp:150.5 error:&error], "top up 150.5 is refused");
        check(fabs(t1.credit - (19.40)) < 0.005, "credit is 19.40");
        before = [TravelCard farebox].credit;
        check(![t1 ride:150.5 error:&error], "pay a fare with 150.5 is refused");
        check(fabs([TravelCard farebox].credit - before - (0)) < 0.005, "credit of farebox went up by 0");
        check(fabs(t1.credit - (19.40)) < 0.005, "credit is 19.40");
    }
    if (fails == 0) {
        printf("PASS objc: %d checks\n", checks);
    } else {
        printf("FAIL objc: %d of %d checks failed\n", fails, checks);
    }
    return fails;
}
