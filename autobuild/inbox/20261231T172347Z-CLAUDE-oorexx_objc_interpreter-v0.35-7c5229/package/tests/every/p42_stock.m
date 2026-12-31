// Package store. Derived from Plan42 statements. Change the statements, not this file.
// Objective-C in Apple's style: properties, initializers that may answer nil,
// actions that answer BOOL and give their reason through NSError **.
#import <Foundation/Foundation.h>
#include <math.h>

static NSString *const P42ErrorDomain = @"store";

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

@interface Shelf : NSObject
@property (nonatomic) double stock;
@property (nonatomic) double price;
@property (nonatomic, readonly) double worth;
@property (nonatomic, readonly) double tax;
@property (nonatomic, readonly) double total;
@property (nonatomic, readonly) double meanPrice;
- (instancetype)init;
- (BOOL)restock:(double)pieces error:(NSError **)error;
- (BOOL)sale:(double)pieces error:(NSError **)error;
@end

@implementation Shelf

- (instancetype)init {
    self = [super init];
    if (self) {
        _stock = 10;
        _price = 2.35;
    }
    return self;
}

// Put goods on a shelf.
- (BOOL)restock:(double)pieces error:(NSError **)error {
    if (pieces < 1 || pieces > 1000) {
        return P42Refuse(@"the pieces must be from 1 to 1000", error);
    }
    if (self.stock + pieces > 1000) {
        return P42Refuse(@"the stock must be from 0 to 1000", error);
    }
    self.stock = self.stock + pieces;
    return YES;
}

// Sell from a shelf.
- (BOOL)sale:(double)pieces error:(NSError **)error {
    if (pieces < 1 || pieces > 1000) {
        return P42Refuse(@"the pieces must be from 1 to 1000", error);
    }
    if (self.stock - pieces < 0) {
        return P42Refuse(@"the stock must be from 0 to 1000", error);
    }
    self.stock = self.stock - pieces;
    return YES;
}

// The worth is the stock times the price.
- (double)worth {
    double value = self.stock;
    value = value * self.price;
    return P42Round(value, 2, NO);
}

// The tax is 20 percent of the worth.
- (double)tax {
    double value = (self.worth * 20 / 100);
    return P42Round(value, 2, NO);
}

// The total is the worth plus the tax.
- (double)total {
    double value = self.worth;
    value = value + self.tax;
    return P42Round(value, 2, NO);
}

// The mean price is the total divided by the stock.
- (double)meanPrice {
    double value = self.total;
    value = value / self.stock;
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
        Shelf *t1 = [[Shelf alloc] init];
        check(t1 != nil, "a shelf is made");
        check([t1 restock:5 error:&error], "put goods on 5 is done");
        check(fabs(t1.stock - (15)) < 0.005, "stock is 15");
        Shelf *t2 = [[Shelf alloc] init];
        check(t2 != nil, "a shelf is made");
        check(![t2 restock:1001 error:&error], "put goods on 1001 is refused");
        check(fabs(t2.stock - (10)) < 0.005, "stock is 10");
        Shelf *t3 = [[Shelf alloc] init];
        check(t3 != nil, "a shelf is made");
        check([t3 restock:5 error:&error], "put goods on 5 is done");
        check([t3 sale:3 error:&error], "sell from 3 is done");
        check(fabs(t3.stock - (12)) < 0.005, "stock is 12");
        Shelf *t4 = [[Shelf alloc] init];
        check(t4 != nil, "a shelf is made");
        check(![t4 sale:1001 error:&error], "sell from 1001 is refused");
        check(fabs(t4.stock - (10)) < 0.005, "stock is 10");
    }
    if (fails == 0) {
        printf("PASS objc: %d checks\n", checks);
    } else {
        printf("FAIL objc: %d of %d checks failed\n", fails, checks);
    }
    return fails;
}
