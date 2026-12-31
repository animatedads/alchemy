// Package kitchen. Derived from Plan42 statements. Change the statements, not this file.
// Objective-C in Apple's style: properties, initializers that may answer nil,
// actions that answer BOOL and give their reason through NSError **.
#import <Foundation/Foundation.h>
#include <math.h>

static NSString *const P42ErrorDomain = @"kitchen";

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

@interface Kettle : NSObject
@property (nonatomic) double waterLevel;
@property (nonatomic) double temperature;
@property (nonatomic, readonly) double degreesFahrenheit;
- (instancetype)init;
- (BOOL)fill:(double)volume error:(NSError **)error;
- (BOOL)pour:(double)volume error:(NSError **)error;
- (BOOL)warm:(double)heat error:(NSError **)error;
@end

@implementation Kettle

- (instancetype)init {
    self = [super init];
    if (self) {
        _waterLevel = 0;
        _temperature = 20;
    }
    return self;
}

// Pour water into a kettle.
- (BOOL)fill:(double)volume error:(NSError **)error {
    if (volume <= 0) {
        return P42Refuse(@"a volume must be more than zero", error);
    }
    if (volume < 0 || volume > 2) {
        return P42Refuse(@"the volume must be from 0 to 2", error);
    }
    if (self.waterLevel + volume > 1.7) {
        return P42Refuse(@"the water level must be from 0 to 1.7", error);
    }
    self.waterLevel = self.waterLevel + volume;
    return YES;
}

// Pour water from a kettle.
- (BOOL)pour:(double)volume error:(NSError **)error {
    if (volume <= 0) {
        return P42Refuse(@"a volume must be more than zero", error);
    }
    if (volume < 0 || volume > 2) {
        return P42Refuse(@"the volume must be from 0 to 2", error);
    }
    if (self.waterLevel - volume < 0) {
        return P42Refuse(@"the water level must be from 0 to 1.7", error);
    }
    self.waterLevel = self.waterLevel - volume;
    return YES;
}

// Warm a kettle.
- (BOOL)warm:(double)heat error:(NSError **)error {
    if (heat < 0 || heat > 100) {
        return P42Refuse(@"the heat must be from 0 to 100", error);
    }
    if (self.temperature + heat > 100) {
        return P42Refuse(@"the temperature must be from 0 to 100", error);
    }
    self.temperature = self.temperature + heat;
    return YES;
}

// The degrees fahrenheit is the temperature times 9 divided by 5 plus 32.
- (double)degreesFahrenheit {
    double value = self.temperature;
    value = value * 9;
    value = value / 5;
    value = value + 32;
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
        Kettle *t1 = [[Kettle alloc] init];
        check(t1 != nil, "a kettle is made");
        check([t1 fill:5 error:&error], "pour water into 5 is done");
        check(fabs(t1.waterLevel - (5)) < 0.005, "water level is 5");
        Kettle *t2 = [[Kettle alloc] init];
        check(t2 != nil, "a kettle is made");
        check(![t2 fill:0 error:&error], "pour water into 0 is refused");
        check(fabs(t2.waterLevel - (0)) < 0.005, "water level is 0");
        Kettle *t3 = [[Kettle alloc] init];
        check(t3 != nil, "a kettle is made");
        check(![t3 fill:3 error:&error], "pour water into 3 is refused");
        check(fabs(t3.waterLevel - (0)) < 0.005, "water level is 0");
        Kettle *t4 = [[Kettle alloc] init];
        check(t4 != nil, "a kettle is made");
        check([t4 fill:5 error:&error], "pour water into 5 is done");
        check([t4 pour:3 error:&error], "pour water from 3 is done");
        check(fabs(t4.waterLevel - (2)) < 0.005, "water level is 2");
        Kettle *t5 = [[Kettle alloc] init];
        check(t5 != nil, "a kettle is made");
        check(![t5 pour:0 error:&error], "pour water from 0 is refused");
        check(fabs(t5.waterLevel - (0)) < 0.005, "water level is 0");
        Kettle *t6 = [[Kettle alloc] init];
        check(t6 != nil, "a kettle is made");
        check(![t6 pour:3 error:&error], "pour water from 3 is refused");
        check(fabs(t6.waterLevel - (0)) < 0.005, "water level is 0");
        Kettle *t7 = [[Kettle alloc] init];
        check(t7 != nil, "a kettle is made");
        check([t7 warm:5 error:&error], "warm 5 is done");
        check(fabs(t7.temperature - (25)) < 0.005, "temperature is 25");
        Kettle *t8 = [[Kettle alloc] init];
        check(t8 != nil, "a kettle is made");
        check(![t8 warm:101 error:&error], "warm 101 is refused");
        check(fabs(t8.temperature - (20)) < 0.005, "temperature is 20");
    }
    if (fails == 0) {
        printf("PASS objc: %d checks\n", checks);
    } else {
        printf("FAIL objc: %d of %d checks failed\n", fails, checks);
    }
    return fails;
}
