// Package library. Derived from Plan42 statements. Change the statements, not this file.
// Objective-C in Apple's style: properties, initializers that may answer nil,
// actions that answer BOOL and give their reason through NSError **.
#import <Foundation/Foundation.h>
#include <math.h>

static NSString *const P42ErrorDomain = @"library";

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

@interface Member : NSObject
@property (nonatomic) double loanCount;
@property (nonatomic) double loanLimit;
- (instancetype)initWithLoanLimit:(double)loanLimit;
- (BOOL)lend:(double)books error:(NSError **)error;
- (BOOL)takeBack:(double)books error:(NSError **)error;
@end

@implementation Member

- (instancetype)initWithLoanLimit:(double)loanLimit {
    self = [super init];
    if (self) {
        _loanCount = 0;
        _loanLimit = loanLimit;
    }
    return self;
}

// Lend books to a member.
- (BOOL)lend:(double)books error:(NSError **)error {
    if (self.loanCount + books > self.loanLimit) {
        return P42Refuse(@"the loan count must not go over the loan limit", error);
    }
    self.loanCount = self.loanCount + books;
    return YES;
}

// Take books from a member.
- (BOOL)takeBack:(double)books error:(NSError **)error {
    if (self.loanCount - books < 0) {
        return P42Refuse(@"the loan count must not go under zero", error);
    }
    self.loanCount = self.loanCount - books;
    return YES;
}

@end

@interface JuniorMember : Member
- (instancetype)initWithLoanLimit:(double)loanLimit;
- (BOOL)lend:(double)books error:(NSError **)error;
@end

@implementation JuniorMember

- (instancetype)initWithLoanLimit:(double)loanLimit {
    self = [super initWithLoanLimit:loanLimit];
    if (self) {
    }
    return self;
}

// Lend books to a junior member.
- (BOOL)lend:(double)books error:(NSError **)error {
    if (YES) {
        return P42Refuse(@"a junior member does not permit lends", error);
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
        Member *t1 = [[Member alloc] initWithLoanLimit:0];
        check(t1 != nil, "a member is made");
        check([t1 lend:5 error:&error], "lend books to 5 is done");
        check(fabs(t1.loanCount - (5)) < 0.005, "loan count is 5");
        Member *t2 = [[Member alloc] initWithLoanLimit:0];
        check(t2 != nil, "a member is made");
        check([t2 lend:5 error:&error], "lend books to 5 is done");
        check([t2 takeBack:3 error:&error], "take books from 3 is done");
        check(fabs(t2.loanCount - (2)) < 0.005, "loan count is 2");
        JuniorMember *t3 = [[JuniorMember alloc] initWithLoanLimit:0];
        check(t3 != nil, "a junior member is made");
        check(![t3 lend:40 error:&error], "lend books to 40 is refused");
        check(fabs(t3.loanCount - (0)) < 0.005, "loan count is 0");
        check(![t3 takeBack:40 error:&error], "take books from 40 is refused");
        check(fabs(t3.loanCount - (0)) < 0.005, "loan count is 0");
        check(![t3 lend:70 error:&error], "lend books to 70 is refused");
        check(fabs(t3.loanCount - (0)) < 0.005, "loan count is 0");
        check(![t3 takeBack:70 error:&error], "take books from 70 is refused");
        check(fabs(t3.loanCount - (0)) < 0.005, "loan count is 0");
        check(![t3 lend:0 error:&error], "lend books to 0 is refused");
        check(fabs(t3.loanCount - (0)) < 0.005, "loan count is 0");
        check([t3 takeBack:0 error:&error], "take books from 0 is done");
        check(fabs(t3.loanCount - (0)) < 0.005, "loan count is 0");
        check(![t3 lend:25 error:&error], "lend books to 25 is refused");
        check(fabs(t3.loanCount - (0)) < 0.005, "loan count is 0");
        check(![t3 takeBack:25 error:&error], "take books from 25 is refused");
        check(fabs(t3.loanCount - (0)) < 0.005, "loan count is 0");
        check(![t3 lend:150.5 error:&error], "lend books to 150.5 is refused");
        check(fabs(t3.loanCount - (0)) < 0.005, "loan count is 0");
        check(![t3 takeBack:150.5 error:&error], "take books from 150.5 is refused");
        check(fabs(t3.loanCount - (0)) < 0.005, "loan count is 0");
    }
    if (fails == 0) {
        printf("PASS objc: %d checks\n", checks);
    } else {
        printf("FAIL objc: %d of %d checks failed\n", fails, checks);
    }
    return fails;
}
