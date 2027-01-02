#import "Product.h"
@interface Warehouse : NSObject <NSFastEnumeration> { NSMutableDictionary *bySKU; NSMutableArray *journal; money_t takings; }
- (void)stock:(Product *)p count:(NSInteger)n;
- (BOOL)sell:(NSString *)sku count:(NSInteger)n error:(NSError **)err;
- (money_t)takings;
- (money_t)value;
- (id)objectForKeyedSubscript:(id)k;
@end
@interface Warehouse (Reporting) - (NSString *)report; - (NSArray *)journal; @end
extern NSString *const WarehouseErrorDomain;
enum { WarehouseNoSuchProduct = 100, WarehouseTooFew };
