// Package power. Derived from Plan42 statements. Change the statements, not this file.
// Objective-C in Apple's style: properties, initializers that may answer nil,
// actions that answer BOOL and give their reason through NSError **.
#import <Foundation/Foundation.h>
#include <math.h>

static NSString *const P42ErrorDomain = @"power";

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

@interface Battery : NSObject
@property (nonatomic) double charge;
@property (nonatomic) double capacity;
@property (nonatomic, readonly) double level;
- (instancetype)initWithCapacity:(double)capacity;
- (BOOL)load:(double)energy error:(NSError **)error;
- (BOOL)draw:(double)energy error:(NSError **)error;
@end

@implementation Battery

- (instancetype)initWithCapacity:(double)capacity {
    self = [super init];
    if (self) {
        if (capacity < 1 || capacity > 100000) {
            return nil;   // the capacity must be from 1 to 100000
        }
        _charge = 0;
        _capacity = capacity;
    }
    return self;
}

// Charge a battery.
- (BOOL)load:(double)energy error:(NSError **)error {
    if (energy < 0 || energy > 5000) {
        return P42Refuse(@"the energy must be from 0 to 5000", error);
    }
    if (self.charge + energy > 100000) {
        return P42Refuse(@"the charge must be from 0 to 100000", error);
    }
    if (self.charge + energy > self.capacity) {
        return P42Refuse(@"the charge must not go over the capacity", error);
    }
    self.charge = self.charge + energy;
    return YES;
}

// Use a battery.
- (BOOL)draw:(double)energy error:(NSError **)error {
    if (energy < 0 || energy > 5000) {
        return P42Refuse(@"the energy must be from 0 to 5000", error);
    }
    if (self.charge - energy < 0) {
        return P42Refuse(@"the charge must be from 0 to 100000", error);
    }
    self.charge = self.charge - energy;
    return YES;
}

// The level is the charge times 100 divided by the capacity.
- (double)level {
    double value = self.charge;
    value = value * 100;
    value = value / self.capacity;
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
        Battery *t1 = [[Battery alloc] initWithCapacity:0];
        check(t1 != nil, "a battery is made");
        check([t1 load:5 error:&error], "charge 5 is done");
        check(fabs(t1.charge - (5)) < 0.005, "charge is 5");
        Battery *t2 = [[Battery alloc] initWithCapacity:0];
        check(t2 != nil, "a battery is made");
        check(![t2 load:5001 error:&error], "charge 5001 is refused");
        check(fabs(t2.charge - (0)) < 0.005, "charge is 0");
        Battery *t3 = [[Battery alloc] initWithCapacity:0];
        check(t3 != nil, "a battery is made");
        check([t3 load:5 error:&error], "charge 5 is done");
        check([t3 draw:3 error:&error], "use 3 is done");
        check(fabs(t3.charge - (2)) < 0.005, "charge is 2");
        Battery *t4 = [[Battery alloc] initWithCapacity:0];
        check(t4 != nil, "a battery is made");
        check(![t4 draw:5001 error:&error], "use 5001 is refused");
        check(fabs(t4.charge - (0)) < 0.005, "charge is 0");
    }
    if (fails == 0) {
        printf("PASS objc: %d checks\n", checks);
    } else {
        printf("FAIL objc: %d of %d checks failed\n", fails, checks);
    }
    return fails;
}
