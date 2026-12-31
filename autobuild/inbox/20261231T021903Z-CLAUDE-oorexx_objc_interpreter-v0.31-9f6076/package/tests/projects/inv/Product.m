#import "Product.h"
#import "Supplier.h"
NSString * const ProductStockDidChangeNotification = @"ProductStockDidChange";
NSString *const ProductOldLevelKey = @"old";
@interface Product () - (void)announceFrom:(NSInteger)old; @end
@implementation Product
@synthesize sku = _sku, level = _level, supplier = _supplier;
- (id)init { return [self initWithSKU:nil price:MONEY_ZERO]; }
- (id)initWithSKU:(NSString *)sku price:(money_t)price
{
    if (sku == nil) { [self release]; return nil; }
    if ((self = [super init]) != nil) { _sku = [sku copy]; _price = price; state = ProductStateActive; }
    return self;
}
- (void)dealloc { _supplier = nil; RELEASE_SAFELY(_sku); [super dealloc]; }
- (id)copyWithZone:(NSZone *)zone { Product *p = [[[self class] allocWithZone:zone] initWithSKU:[_sku stringByAppendingString:@"-copy"] price:_price]; p->_level = _level; p->state = state; return p; }
- (money_t)price { return _price; }
- (void)setLevel:(NSInteger)level { NSInteger old = _level; if (old == level) return; _level = level; touched++; [self announceFrom:old]; if (level < 0) state |= ProductStateOnOrder; else state &= ~ProductStateOnOrder; }
- (BOOL)isActive { return (state & (ProductStateActive | ProductStateDiscontinued)) == ProductStateActive; }
- (void)announceFrom:(NSInteger)old { [[NSNotificationCenter defaultCenter] postNotificationName:ProductStockDidChangeNotification object:self userInfo:[NSDictionary dictionaryWithObject:[NSNumber numberWithInteger:old] forKey:ProductOldLevelKey]]; }
- (NSComparisonResult)compare:(Product *)o { return [_sku compare:o->_sku options:NSNumericSearch | NSCaseInsensitiveSearch]; }
- (NSString *)description { char b[64]; return [NSString stringWithFormat:@"%@ %s x%ld (%@)%@", _sku, money_format(_price, b, sizeof b), (long)_level, _supplier.name ?: @"nobody", state & ProductStateOnOrder ? @" on order" : @""]; }
@end
@implementation Perishable
@synthesize bestBefore = _bestBefore;
- (void)dealloc { [_bestBefore release]; [super dealloc]; }
- (id)copyWithZone:(NSZone *)zone { Perishable *p = [super copyWithZone:zone]; p.bestBefore = _bestBefore; return p; }
- (unsigned)discountInBasisPoints { NSTimeInterval left = [_bestBefore timeIntervalSinceReferenceDate] - 1000.0; return left < 0 ? 9000 : left < 86400 ? 3333 : 0; }
@end
