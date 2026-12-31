#import "Warehouse.h"
#import "Supplier.h"
static void add(Warehouse *w, Class k, NSString *sku, pence_t p, const char *cur, int n, Supplier *s) { Product *x = [[k alloc] initWithSKU:sku price:money_make(p, cur)]; [s supply:x]; [w stock:x count:n]; if ([x isKindOfClass:[Perishable class]]) [(Perishable *)x setBestBefore:[NSDate dateWithTimeIntervalSinceReferenceDate:n * 1000.0 - 500]]; [x release]; }
int main(int argc, char **argv)
{
    NSAutoreleasePool *pool = [[NSAutoreleasePool alloc] init]; Warehouse *w = [[Warehouse alloc] init]; Supplier *a = [Supplier supplierNamed:@"Acme"], *b = [Supplier supplierNamed:@"Bolt & Co"]; char buf[64];
    add(w, [Product class], @"nut-10", 125, "GBP", 40, a); add(w, [Product class], @"nut-9", 123456789, "GBP", 2, b); add(w, [Perishable class], @"Milk", 101, "GBP", 1, a); add(w, [Perishable class], @"cheese", 999, "GBP", 5, nil); add(w, [Product class], @"wine", 1200, "EUR", 6, b);
    printf("%s\n", [[w report] UTF8String]); printf("%s\n", money_format([w value], buf, sizeof buf));
    static const struct { const char *sku; int n; } sales[] = { { "nut-10", 41 }, { "nut-10", 40 }, { "Milk", 1 }, { "cheese", 2 }, { "wine", 1 }, { "tea", 1 } };
    for (unsigned i = 0; i < sizeof sales / sizeof *sales; i++) { NSError *e = nil; if (![w sell:[NSString stringWithUTF8String:sales[i].sku] count:sales[i].n error:&e]) printf("%s %ld %s [%s]\n", [[e domain] UTF8String], (long)[e code], [[e localizedDescription] UTF8String], [[[e userInfo] objectForKey:@"sku"] UTF8String]); }
    printf("%s\n", money_format([w takings], buf, sizeof buf)); [b supply:w[@"nut-10"]]; printf("%lu %lu %s\n", (unsigned long)[a.products count], (unsigned long)[b.products count], [[[w[@"nut-10"] supplier] name] UTF8String]);
    Perishable *c = [w[@"cheese"] copy]; printf("%s %d %d\n", [[c description] UTF8String], [c.bestBefore isEqual:[w[@"cheese"] bestBefore]], c.active); c.level = -1; printf("%s\n", [[c description] UTF8String]); [c release];
    printf("%s\n", [[[w journal] componentsJoinedByString:@", "] UTF8String]); printf("%d %lld %lld\n", [[Product alloc] init] == nil, money_percent(250, 5000, ROUND_UP), money_percent(251, 9999, ROUND_DOWN)); DLog(@"never %d", 1); [w release]; [pool drain]; return 0;
}
