// expect DECLARED_LATER 70 arc
// Package plant. Derived from Plan42 statements. Change the statements, not this file.
// Objective-C in Apple's style: properties, initializers that may answer nil,
// actions that answer BOOL and give their reason through NSError **.
#import <Foundation/Foundation.h>
#include <math.h>

static NSString *const P42ErrorDomain = @"plant";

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

@interface Tank : NSObject
@property (nonatomic) double level;
- (instancetype)init;
- (BOOL)fill:(double)volume error:(NSError **)error;
- (BOOL)drain:(double)volume error:(NSError **)error;
@end

@implementation Tank

- (instancetype)init {
    self = [super init];
    if (self) {
        _level = 5000;
    }
    return self;
}

// Pour water into a tank.
- (BOOL)fill:(double)volume error:(NSError **)error {
    if (volume < 0 || volume > 2000) {
        return P42Refuse(@"the volume must be from 0 to 2000", error);
    }
    if (self.level + volume > 9000) {
        return P42Refuse(@"the level must be from 0 to 9000", error);
    }
    self.level = self.level + volume;
    return YES;
}

// Let water out of a tank.
- (BOOL)drain:(double)volume error:(NSError **)error {
    double fee = volume >= 500 ? 1 + volume * 0.03 : 2.5 + volume * 0;
    fee = P42Round(fee, 1, NO);
    if (volume < 0 || volume > 2000) {
        return P42Refuse(@"the volume must be from 0 to 2000", error);
    }
    if (self.level - (volume + fee) < 0) {
        return P42Refuse(@"the level must be from 0 to 9000", error);
    }
    if (![[Pot overflow] topUp:fee error:error]) {
        return NO;
    }
    self.level = self.level - volume;
    self.level = self.level - fee;
    return YES;
}

@end

@interface Pot : NSObject
@property (nonatomic) double level;
- (instancetype)init;
- (BOOL)topUp:(double)volume error:(NSError **)error;
+ (Pot *)overflow;
@end

@implementation Pot

- (instancetype)init {
    self = [super init];
    if (self) {
        _level = 0;
    }
    return self;
}

// Add water to a pot.
- (BOOL)topUp:(double)volume error:(NSError **)error {
    if (volume < 0 || volume > 2000) {
        return P42Refuse(@"the volume must be from 0 to 2000", error);
    }
    if (self.level + volume > 9000) {
        return P42Refuse(@"the level must be from 0 to 9000", error);
    }
    if (self.level + volume > 5) {
        return P42Refuse(@"the level must not go over 5", error);
    }
    self.level = self.level + volume;
    return YES;
}

// One pot for everybody: overflow.
+ (Pot *)overflow {
    static Pot *shared = nil;
    if (shared == nil) {
        shared = [[Pot alloc] init];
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
        Tank *t1 = [[Tank alloc] init];
        check(t1 != nil, "a tank is made");
        check([t1 fill:40 error:&error], "pour water into 40 is done");
        check(fabs(t1.level - (5040)) < 0.005, "level is 5040");
        before = [Pot overflow].level;
        check([t1 drain:40 error:&error], "let water out of 40 is done");
        check(fabs([Pot overflow].level - before - (2.5)) < 0.005, "level of overflow went up by 2.5");
        check(fabs(t1.level - (4997.5)) < 0.005, "level is 4997.5");
        check([t1 fill:70 error:&error], "pour water into 70 is done");
        check(fabs(t1.level - (5067.5)) < 0.005, "level is 5067.5");
        before = [Pot overflow].level;
        check([t1 drain:70 error:&error], "let water out of 70 is done");
        check(fabs([Pot overflow].level - before - (2.5)) < 0.005, "level of overflow went up by 2.5");
        check(fabs(t1.level - (4995.0)) < 0.005, "level is 4995.0");
        check([t1 fill:0 error:&error], "pour water into 0 is done");
        check(fabs(t1.level - (4995.0)) < 0.005, "level is 4995.0");
        before = [Pot overflow].level;
        check(![t1 drain:0 error:&error], "let water out of 0 is refused");
        check(fabs([Pot overflow].level - before - (0)) < 0.005, "level of overflow went up by 0");
        check(fabs(t1.level - (4995.0)) < 0.005, "level is 4995.0");
        check([t1 fill:25 error:&error], "pour water into 25 is done");
        check(fabs(t1.level - (5020.0)) < 0.005, "level is 5020.0");
        before = [Pot overflow].level;
        check(![t1 drain:25 error:&error], "let water out of 25 is refused");
        check(fabs([Pot overflow].level - before - (0)) < 0.005, "level of overflow went up by 0");
        check(fabs(t1.level - (5020.0)) < 0.005, "level is 5020.0");
        check([t1 fill:150.5 error:&error], "pour water into 150.5 is done");
        check(fabs(t1.level - (5170.5)) < 0.005, "level is 5170.5");
        before = [Pot overflow].level;
        check(![t1 drain:150.5 error:&error], "let water out of 150.5 is refused");
        check(fabs([Pot overflow].level - before - (0)) < 0.005, "level of overflow went up by 0");
        check(fabs(t1.level - (5170.5)) < 0.005, "level is 5170.5");
        Pot *t2 = [[Pot alloc] init];
        check(t2 != nil, "a pot is made");
        check([t2 topUp:5 error:&error], "add water to 5 is done");
        check(fabs(t2.level - (5)) < 0.005, "level is 5");
        Pot *t3 = [[Pot alloc] init];
        check(t3 != nil, "a pot is made");
        check(![t3 topUp:2001 error:&error], "add water to 2001 is refused");
        check(fabs(t3.level - (0)) < 0.005, "level is 0");
    }
    if (fails == 0) {
        printf("PASS objc: %d checks\n", checks);
    } else {
        printf("FAIL objc: %d of %d checks failed\n", fails, checks);
    }
    return fails;
}
