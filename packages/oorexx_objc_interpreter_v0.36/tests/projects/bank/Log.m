#import "Log.h"
static Logger *shared = nil;
@implementation Logger
+ (Logger *)shared { if (!shared) shared = [[self alloc] init]; return shared; }
- (void)line:(NSString *)s file:(const char *)f { _lines++; NSLog(@"%@: %@", [@(f) lastPathComponent], s); }
@end
