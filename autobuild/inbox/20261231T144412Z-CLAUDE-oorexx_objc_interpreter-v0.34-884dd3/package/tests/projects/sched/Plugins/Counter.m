#import "Plugin.h"
extern int runs; int runs = 0;
PLUGIN(Counter) - (void)willRun:(Task *)t { runs++; } @end
