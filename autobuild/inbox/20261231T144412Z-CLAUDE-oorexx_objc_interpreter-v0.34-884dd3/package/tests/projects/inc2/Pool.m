#include "Pool.h"
#define T double
#define N Double
#include "list.inc"
static int made; 
@interface Pool () { DoubleList _sizes; } @end
@implementation Pool - (void)add:(id<Sized>)x { DoublePush(&_sizes, x.size); members++; made++; } - (double)size { return DoubleSum(&_sizes) + made; } - (void)dealloc { free(_sizes.at); puts("pool"); } @end
@implementation NSNumber (Sized) - (double)size { return self.doubleValue; } @end
