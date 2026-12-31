#import "Util.h"
static const char *seed = "HTTP";
NSString *status(int code) { switch (code / 100) { case 2: return [NSString stringWithFormat:@"%s ok", seed]; case 4: case 5: return [NSString stringWithFormat:@"%s error %d", seed, code]; default: return @"?"; } }
