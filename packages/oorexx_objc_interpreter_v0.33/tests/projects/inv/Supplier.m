#import "Supplier.h"
#import "Product.h"
@implementation Supplier
@synthesize name; @dynamic products;
static NSMutableDictionary *all;
+ (void)initialize { if (self == [Supplier class]) all = [[NSMutableDictionary alloc] initWithCapacity:4]; }
+ (Supplier *)supplierNamed:(NSString *)n { Supplier *s = [all objectForKey:n]; if (!s) { s = [[[self alloc] init] autorelease]; s.name = n; [all setObject:s forKey:n]; } return s; }
- (id)init { if (!(self = [super init])) return nil; products = [[NSMutableArray alloc] init]; return self; }
- (void)dealloc { [products makeObjectsPerformSelector:@selector(setSupplier:) withObject:nil]; [products release]; self.name = nil; [super dealloc]; }
- (NSArray *)products { return [NSArray arrayWithArray:products]; }
- (void)supply:(Product *)p { [p.supplier drop:p]; [products addObject:p]; p.supplier = self; }
- (void)drop:(Product *)p { if (p.supplier == self) { p.supplier = nil; [products removeObject:p]; } }
@end
