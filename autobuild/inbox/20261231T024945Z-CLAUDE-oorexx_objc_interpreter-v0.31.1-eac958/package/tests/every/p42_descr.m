// Package post. Derived from Plan42 statements. Change the statements, not this file.
// Objective-C in Apple's style: properties, initializers that may answer nil,
// actions that answer BOOL and give their reason through NSError **.
#import <Foundation/Foundation.h>
#include <math.h>

static NSString *const P42ErrorDomain = @"post";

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

@interface Parcel : NSObject
@property (nonatomic) double weight;
@property (nonatomic) double description;
@property (nonatomic) double hash;
- (instancetype)init;
- (BOOL)add:(double)extra error:(NSError **)error;
@end

@implementation Parcel

- (instancetype)init {
    self = [super init];
    if (self) {
        _weight = 1;
        _description = 2;
        _hash = 3;
    }
    return self;
}

// Add to a parcel.
- (BOOL)add:(double)extra error:(NSError **)error {
    if (extra < 0 || extra > 30) {
        return P42Refuse(@"the extra must be from 0 to 30", error);
    }
    if (self.weight + extra > 30) {
        return P42Refuse(@"the weight must be from 0 to 30", error);
    }
    self.weight = self.weight + extra;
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
        Parcel *t1 = [[Parcel alloc] init];
        check(t1 != nil, "a parcel is made");
        check([t1 add:5 error:&error], "add to 5 is done");
        check(fabs(t1.weight - (6)) < 0.005, "weight is 6");
        Parcel *t2 = [[Parcel alloc] init];
        check(t2 != nil, "a parcel is made");
        check(![t2 add:31 error:&error], "add to 31 is refused");
        check(fabs(t2.weight - (1)) < 0.005, "weight is 1");
    }
    if (fails == 0) {
        printf("PASS objc: %d checks\n", checks);
    } else {
        printf("FAIL objc: %d of %d checks failed\n", fails, checks);
    }
    return fails;
}
