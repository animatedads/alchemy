#import "Plugin.h"
@interface Repeat : NSObject <Plugin> { int times; } @end
@implementation Repeat
REGISTER_PLUGIN
+ (NSString *)key { return @"repeat"; }
- (id)init { if ((self = [super init])) times = 2; return self; }
- (void)configure:(NSDictionary *)d { times = [d[@"times"] intValue]; }
- (id)run:(id)i { NSMutableString *s = [NSMutableString new]; for (int k = 0; k < times; k++) [s appendString:i]; return s; }
@end
