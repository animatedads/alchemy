#import "Checkout.h"
#import "Rules.h"
#import <dispatch/dispatch.h>
@implementation Checkout { Basket *_b; NSDictionary *_stock; dispatch_queue_t _q; }
- (instancetype)initWithBasket:(Basket *)b stock:(NSDictionary *)s { if ((self = [super init])) { _b = b; _stock = [s copy]; _q = dispatch_queue_create("checkout", DISPATCH_QUEUE_SERIAL); } return self; } - (void)dealloc { printf("checkout gone\n"); }
- (void)finish:(void (^)(void))b { b(); }
- (Result *)inStock { for (Item *i in _b) if (_b[i].integerValue > [_stock[i.sku] integerValue]) return [Result fail:1 :[NSString stringWithFormat:@"only %@ of %@", _stock[i.sku] ?: @0, i]]; return [Result ok:_b]; }
- (Result *)total:(Basket *)b { NSDecimalNumber *t = NSDecimalNumber.zero; for (Item *i in b) t = [t decimalNumberByAdding:[i.price decimalNumberByMultiplyingBy:[NSDecimalNumber decimalNumberWithDecimal:b[i].decimalValue]]]; NSDecimalNumber *all = t; for (id<Rule> r in RuleBook.rules) { NSDecimalNumber *d = [r discountOn:b total:all]; if (!d) continue; t = [t decimalNumberBySubtracting:d]; if ([self.delegate respondsToSelector:@selector(checkout:didApply:amount:)]) [self.delegate checkout:self didApply:r.title amount:d]; } return [Result ok:t]; }
- (void)pay:(NSString *)cash done:(CheckoutDone)done { weakify(self); dispatch_async(_q, ^{ strongify(self); Result *r = self ? [[[self inStock] then:^Result *(Basket *b) { return [self total:b]; }] then:^Result *(NSDecimalNumber *t) { NSDecimalNumber *c = [NSDecimalNumber decimalNumberWithString:cash]; if ([c compare:t] == NSOrderedAscending) return [Result fail:2 :[NSString stringWithFormat:@"%@ is short of %@", c, t]]; return [Result ok:[NSString stringWithFormat:@"paid %@, change %@", t, [c decimalNumberBySubtracting:t]]]; }] : [Result fail:3 :@"closed"]; [self performSelectorOnMainThread:@selector(finish:) withObject:^{ done(r); } waitUntilDone:NO]; }); }
@end
