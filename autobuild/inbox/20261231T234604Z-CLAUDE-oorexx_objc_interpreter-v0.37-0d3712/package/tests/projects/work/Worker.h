#import "Core/Util.h"
@interface Worker : NSObject
- (void)add:(NSString *)name cost:(int)c;
- (NSDictionary<NSString *, NSNumber *> *)run;
@end
