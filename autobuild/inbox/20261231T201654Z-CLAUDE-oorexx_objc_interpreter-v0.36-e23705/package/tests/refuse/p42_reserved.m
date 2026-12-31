// expect PARSE 36 arc
// Package words. Derived from Plan42 statements. Change the statements, not this file.
// Objective-C in Apple's style: properties, initializers that may answer nil,
// actions that answer BOOL and give their reason through NSError **.
#import <Foundation/Foundation.h>
#include <math.h>

static NSString *const P42ErrorDomain = @"words";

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

@interface Default : NSObject
@property (nonatomic) double newValue;
@property (nonatomic) double className;
@property (nonatomic) double copy;
- (instancetype)init;
- (BOOL)switch:(double)int error:(NSError **)error;
- (BOOL)release:(double)int error:(NSError **)error;
@end

@implementation Default

- (instancetype)init {
    self = [super init];
    if (self) {
        _newValue = 5;
        _className = 1;
        _copy = 1;
    }
    return self;
}

// Raise a default.
- (BOOL)switch:(double)int error:(NSError **)error {
    if (int < 0 || int > 100) {
        return P42Refuse(@"the int must be from 0 to 100", error);
    }
    if (self.newValue + int > 100) {
        return P42Refuse(@"the new value must be from 0 to 100", error);
    }
    self.newValue = self.newValue + int;
    return YES;
}

// Lower a default.
- (BOOL)release:(double)int error:(NSError **)error {
    if (int < 0 || int > 100) {
        return P42Refuse(@"the int must be from 0 to 100", error);
    }
    if (self.newValue - int < 0) {
        return P42Refuse(@"the new value must be from 0 to 100", error);
    }
    self.newValue = self.newValue - int;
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
        Default *t1 = [[Default alloc] init];
        check(t1 != nil, "a default is made");
        check([t1 switch:5 error:&error], "raise 5 is done");
        check(fabs(t1.newValue - (10)) < 0.005, "new value is 10");
        Default *t2 = [[Default alloc] init];
        check(t2 != nil, "a default is made");
        check(![t2 switch:101 error:&error], "raise 101 is refused");
        check(fabs(t2.newValue - (5)) < 0.005, "new value is 5");
        Default *t3 = [[Default alloc] init];
        check(t3 != nil, "a default is made");
        check([t3 switch:5 error:&error], "raise 5 is done");
        check([t3 release:3 error:&error], "lower 3 is done");
        check(fabs(t3.newValue - (7)) < 0.005, "new value is 7");
        Default *t4 = [[Default alloc] init];
        check(t4 != nil, "a default is made");
        check(![t4 release:101 error:&error], "lower 101 is refused");
        check(fabs(t4.newValue - (5)) < 0.005, "new value is 5");
    }
    if (fails == 0) {
        printf("PASS objc: %d checks\n", checks);
    } else {
        printf("FAIL objc: %d of %d checks failed\n", fails, checks);
    }
    return fails;
}
