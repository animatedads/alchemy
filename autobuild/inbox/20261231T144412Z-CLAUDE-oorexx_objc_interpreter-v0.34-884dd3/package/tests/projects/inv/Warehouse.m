#import "Warehouse.h"
NSString *const WarehouseErrorDomain = @"org.example.warehouse";
@implementation Warehouse
- (id)init { self = [super init]; if (self) { bySKU = [[NSMutableDictionary alloc] init]; journal = [[NSMutableArray alloc] init]; takings = MONEY_ZERO; [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(stockChanged:) name:ProductStockDidChangeNotification object:nil]; } return self; }
- (void)dealloc { [[NSNotificationCenter defaultCenter] removeObserver:self]; [bySKU release]; [journal release]; [super dealloc]; }
- (void)stockChanged:(NSNotification *)n { Product *p = [n object]; if ([bySKU objectForKey:p.sku] != p) return; [journal addObject:[NSString stringWithFormat:@"%@ %@->%ld", p.sku, [[n userInfo] objectForKey:ProductOldLevelKey], (long)p.level]]; }
- (void)stock:(Product *)p count:(NSInteger)n { [bySKU setObject:p forKey:p.sku]; p.level += n; }
- (BOOL)fail:(NSInteger)code sku:(NSString *)s error:(NSError **)err { if (err) *err = [NSError errorWithDomain:WarehouseErrorDomain code:code userInfo:[NSDictionary dictionaryWithObjectsAndKeys:code == WarehouseTooFew ? @"Too few" : @"No such product", NSLocalizedDescriptionKey, s, @"sku", nil]]; return NO; }
- (BOOL)sell:(NSString *)sku count:(NSInteger)n error:(NSError **)err
{
    Product *p = [bySKU objectForKey:sku]; if (!p) return [self fail:WarehouseNoSuchProduct sku:sku error:err]; if (p.level < n) return [self fail:WarehouseTooFew sku:sku error:err];
    money_t m = [p price]; if ([p respondsToSelector:@selector(discountInBasisPoints)]) m.amount -= money_percent(m.amount, [p discountInBasisPoints], ROUND_HALF_EVEN);
    m.amount *= n; if (money_add(&takings, &m) != 0) ALog(@"cannot add %s to %s", m.currency, takings.currency); p.level -= n; return YES;
}
- (money_t)takings { return takings; }
- (money_t)value { money_t t = MONEY_ZERO; for (Product *p in self) { money_t m = [p price]; m.amount *= p.level; if (money_add(&t, &m)) continue; } return t; }
- (id)objectForKeyedSubscript:(id)k { return [bySKU objectForKey:k]; }
- (NSUInteger)countByEnumeratingWithState:(NSFastEnumerationState *)s objects:(id __unsafe_unretained [])b count:(NSUInteger)n { return [[[bySKU allValues] sortedArrayUsingSelector:@selector(compare:)] countByEnumeratingWithState:s objects:b count:n]; }
@end
@implementation Warehouse (Reporting)
- (NSArray *)journal { return [[journal copy] autorelease]; }
- (NSString *)report { NSMutableString *s = [[NSMutableString alloc] init]; for (Product *p in self) [s appendFormat:@"%@%@", [s length] ? @"\n" : @"", p]; return [s autorelease]; }
@end
