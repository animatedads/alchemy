#import "Plugin.h"
@interface Upper : NSObject <Plugin> @end
@implementation Upper
REGISTER_PLUGIN
+ (NSString *)key { return @"upper"; }
- (id)run:(id)i { return [i uppercaseString]; }
@end
