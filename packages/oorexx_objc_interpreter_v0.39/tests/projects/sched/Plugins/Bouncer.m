#import "Plugin.h"
static NSSet *banned; 
PLUGIN(Bouncer) + (void)initialize { if (self == [Bouncer class]) banned = [NSSet setWithObjects:@"rm -rf", @"reboot", nil]; } - (void)willRun:(Task *)t { } - (BOOL)allows:(Task *)t { return ![banned containsObject:t.title]; } @end
