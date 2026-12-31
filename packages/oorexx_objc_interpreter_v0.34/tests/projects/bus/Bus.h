#import <Foundation/Foundation.h>
typedef void (^BusHandler)(id sender, NSDictionary *info);
@interface Bus : NSObject
+ (instancetype)main;
- (id)on:(NSString *)name owner:(id)owner do:(BusHandler)h;
- (NSUInteger)post:(NSString *)name from:(id)s info:(NSDictionary *)i;
- (void)off:(id)token;
@end
