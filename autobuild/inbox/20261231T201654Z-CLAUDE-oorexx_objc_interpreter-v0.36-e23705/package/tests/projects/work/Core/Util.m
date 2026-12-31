#import "Util.h"
static const int seed = 17;
int checksum(const char *s) { int h = seed; while (*s) h = (h * 31 + *s++) & 0xffff; return h; }
