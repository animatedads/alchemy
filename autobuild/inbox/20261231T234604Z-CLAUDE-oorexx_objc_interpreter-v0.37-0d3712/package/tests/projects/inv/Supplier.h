#import <Foundation/Foundation.h>
@class Product;
@interface Supplier : NSObject { NSString *name; NSMutableArray *products; }
@property (nonatomic, copy) NSString *name;
@property (nonatomic, readonly) NSArray *products;
+ (Supplier *)supplierNamed:(NSString *)n;
- (void)supply:(Product *)p;
- (void)drop:(Product *)p;
@end
