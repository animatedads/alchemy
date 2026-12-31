// Package building. Derived from Plan42 statements. Change the statements, not this file.
// Objective-C in Apple's style: properties, initializers that may answer nil,
// actions that answer BOOL and give their reason through NSError **.
#import <Foundation/Foundation.h>
#include <math.h>

static NSString *const P42ErrorDomain = @"building";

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

@interface Lift : NSObject
@property (nonatomic) double floor;
@property (nonatomic) double topFloor;
@property (nonatomic) double load;
@property (nonatomic, readonly) double roomLeft;
- (instancetype)initWithTopFloor:(double)topFloor;
- (BOOL)rise:(double)storeys error:(NSError **)error;
- (BOOL)sink:(double)storeys error:(NSError **)error;
- (BOOL)board:(double)weight error:(NSError **)error;
@end

@implementation Lift

- (instancetype)initWithTopFloor:(double)topFloor {
    self = [super init];
    if (self) {
        if (topFloor < 1 || topFloor > 60) {
            return nil;   // the top floor must be from 1 to 60
        }
        _floor = 0;
        _topFloor = topFloor;
        _load = 0;
    }
    return self;
}

// Send up a lift.
- (BOOL)rise:(double)storeys error:(NSError **)error {
    if (storeys < 1 || storeys > 62) {
        return P42Refuse(@"the storeys must be from 1 to 62", error);
    }
    if (self.floor + storeys > 60) {
        return P42Refuse(@"the floor must be from -2 to 60", error);
    }
    if (self.floor + storeys > self.topFloor) {
        return P42Refuse(@"the floor must not go over the top floor", error);
    }
    self.floor = self.floor + storeys;
    return YES;
}

// Send down a lift.
- (BOOL)sink:(double)storeys error:(NSError **)error {
    if (storeys < 1 || storeys > 62) {
        return P42Refuse(@"the storeys must be from 1 to 62", error);
    }
    if (self.floor - storeys < -2) {
        return P42Refuse(@"the floor must be from -2 to 60", error);
    }
    self.floor = self.floor - storeys;
    return YES;
}

// Put people into a lift.
- (BOOL)board:(double)weight error:(NSError **)error {
    if (weight < 0 || weight > 800) {
        return P42Refuse(@"the weight must be from 0 to 800", error);
    }
    if (self.load + weight > 800) {
        return P42Refuse(@"the load must be from 0 to 800", error);
    }
    if (self.load + weight > 630) {
        return P42Refuse(@"the load must not go over 630", error);
    }
    self.load = self.load + weight;
    return YES;
}

// The room left is 630 minus the load.
- (double)roomLeft {
    double value = 630;
    value = value - self.load;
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
        Lift *t1 = [[Lift alloc] initWithTopFloor:0];
        check(t1 != nil, "a lift is made");
        check([t1 rise:5 error:&error], "send up 5 is done");
        check(fabs(t1.floor - (5)) < 0.005, "floor is 5");
        Lift *t2 = [[Lift alloc] initWithTopFloor:0];
        check(t2 != nil, "a lift is made");
        check(![t2 rise:63 error:&error], "send up 63 is refused");
        check(fabs(t2.floor - (0)) < 0.005, "floor is 0");
        Lift *t3 = [[Lift alloc] initWithTopFloor:0];
        check(t3 != nil, "a lift is made");
        check([t3 rise:5 error:&error], "send up 5 is done");
        check([t3 sink:3 error:&error], "send down 3 is done");
        check(fabs(t3.floor - (2)) < 0.005, "floor is 2");
        Lift *t4 = [[Lift alloc] initWithTopFloor:0];
        check(t4 != nil, "a lift is made");
        check(![t4 sink:63 error:&error], "send down 63 is refused");
        check(fabs(t4.floor - (0)) < 0.005, "floor is 0");
        Lift *t5 = [[Lift alloc] initWithTopFloor:0];
        check(t5 != nil, "a lift is made");
        check([t5 board:5 error:&error], "put people into 5 is done");
        check(fabs(t5.load - (5)) < 0.005, "load is 5");
        Lift *t6 = [[Lift alloc] initWithTopFloor:0];
        check(t6 != nil, "a lift is made");
        check(![t6 board:801 error:&error], "put people into 801 is refused");
        check(fabs(t6.load - (0)) < 0.005, "load is 0");
    }
    if (fails == 0) {
        printf("PASS objc: %d checks\n", checks);
    } else {
        printf("FAIL objc: %d of %d checks failed\n", fails, checks);
    }
    return fails;
}
