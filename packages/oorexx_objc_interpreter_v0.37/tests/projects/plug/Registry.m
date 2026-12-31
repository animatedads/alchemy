#import "Plugin.h"
#import <dispatch/dispatch.h>
static NSMutableDictionary<NSString *, Class> *table(void) { static NSMutableDictionary *t; static dispatch_once_t once; dispatch_once(&once, ^{ t = [NSMutableDictionary new]; }); return t; }
@implementation Registry
+ (void)add:(Class<Plugin>)c { table()[[c key]] = c; }
+ (id<Plugin>)make:(NSString *)key with:(NSDictionary *)d { id<Plugin> p = [table()[key] new]; if (d && [p respondsToSelector:@selector(configure:)]) [p configure:d]; return p; }
+ (NSArray *)keys { return [table().allKeys sortedArrayUsingSelector:@selector(compare:)]; }
@end
