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

@interface Customer : NSObject
@property (nonatomic, strong) id name;
@property (nonatomic) double points;
- (instancetype)initWithName:(id)name;
- (BOOL)reward:(double)prize error:(NSError **)error;
- (BOOL)redeem:(double)prize error:(NSError **)error;
@end

@implementation Customer

- (instancetype)initWithName:(id)name {
    self = [super init];
    if (self) {
        _name = name;
        _points = 0;
    }
    return self;
}

// Reward a customer.
- (BOOL)reward:(double)prize error:(NSError **)error {
    if (prize < 0 || prize > 500) {
        return P42Refuse(@"the prize must be from 0 to 500", error);
    }
    if (self.points + prize > 10000) {
        return P42Refuse(@"the points must be from 0 to 10000", error);
    }
    self.points = self.points + prize;
    return YES;
}

// Redeem from a customer.
- (BOOL)redeem:(double)prize error:(NSError **)error {
    if (prize < 0 || prize > 500) {
        return P42Refuse(@"the prize must be from 0 to 500", error);
    }
    if (self.points - prize < 0) {
        return P42Refuse(@"the points must be from 0 to 10000", error);
    }
    if (self.points - prize < 0) {
        return P42Refuse(@"the points must not go under zero", error);
    }
    self.points = self.points - prize;
    return YES;
}

@end

@interface GoldCustomer : Customer
@property (nonatomic) double discount;
- (instancetype)initWithName:(id)name;
@end

@implementation GoldCustomer

- (instancetype)initWithName:(id)name {
    self = [super initWithName:name];
    if (self) {
        _discount = 7.5;
    }
    return self;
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
        Customer *t1 = [[Customer alloc] initWithName:@"x"];
        check(t1 != nil, "a customer is made");
        check([t1 reward:5 error:&error], "reward 5 is done");
        check(fabs(t1.points - (5)) < 0.005, "points is 5");
        Customer *t2 = [[Customer alloc] initWithName:@"x"];
        check(t2 != nil, "a customer is made");
        check(![t2 reward:501 error:&error], "reward 501 is refused");
        check(fabs(t2.points - (0)) < 0.005, "points is 0");
        Customer *t3 = [[Customer alloc] initWithName:@"x"];
        check(t3 != nil, "a customer is made");
        check([t3 reward:5 error:&error], "reward 5 is done");
        check([t3 redeem:3 error:&error], "redeem from 3 is done");
        check(fabs(t3.points - (2)) < 0.005, "points is 2");
        Customer *t4 = [[Customer alloc] initWithName:@"x"];
        check(t4 != nil, "a customer is made");
        check(![t4 redeem:501 error:&error], "redeem from 501 is refused");
        check(fabs(t4.points - (0)) < 0.005, "points is 0");
        GoldCustomer *t5 = [[GoldCustomer alloc] initWithName:@"x"];
        check(t5 != nil, "a gold customer is made");
        check([t5 reward:40 error:&error], "reward 40 is done");
        check(fabs(t5.points - (40)) < 0.005, "points is 40");
        check([t5 redeem:40 error:&error], "redeem from 40 is done");
        check(fabs(t5.points - (0)) < 0.005, "points is 0");
        check([t5 reward:70 error:&error], "reward 70 is done");
        check(fabs(t5.points - (70)) < 0.005, "points is 70");
        check([t5 redeem:70 error:&error], "redeem from 70 is done");
        check(fabs(t5.points - (0)) < 0.005, "points is 0");
        check([t5 reward:0 error:&error], "reward 0 is done");
        check(fabs(t5.points - (0)) < 0.005, "points is 0");
        check([t5 redeem:0 error:&error], "redeem from 0 is done");
        check(fabs(t5.points - (0)) < 0.005, "points is 0");
        check([t5 reward:25 error:&error], "reward 25 is done");
        check(fabs(t5.points - (25)) < 0.005, "points is 25");
        check([t5 redeem:25 error:&error], "redeem from 25 is done");
        check(fabs(t5.points - (0)) < 0.005, "points is 0");
        check([t5 reward:150.5 error:&error], "reward 150.5 is done");
        check(fabs(t5.points - (150.5)) < 0.005, "points is 150.5");
        check([t5 redeem:150.5 error:&error], "redeem from 150.5 is done");
        check(fabs(t5.points - (0)) < 0.005, "points is 0");
    }
    if (fails == 0) {
        printf("PASS objc: %d checks\n", checks);
    } else {
        printf("FAIL objc: %d of %d checks failed\n", fails, checks);
    }
    return fails;
}
