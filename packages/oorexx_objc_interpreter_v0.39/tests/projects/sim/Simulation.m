#import "Simulation.h"
#include <math.h>
@implementation Stat - (void)add:(double)v { n++; sum += v; if (n == 1 || v > max) max = v; } - (double)mean { return n ? sum / n : 0; } - (NSString *)description { return [NSString stringWithFormat:@"n=%u mean=%.3f max=%.3f", n, [self mean], max]; }
- (void)encodeWithCoder:(NSCoder *)c { [c encodeValuesOfObjCTypes:"Idd", &n, &sum, &max]; } - (id)initWithCoder:(NSCoder *)c { if ((self = [super init])) [c decodeValuesOfObjCTypes:"Idd", &n, &sum, &max]; return self; } @end
@implementation Simulation
- (id)init { if ((self = [super init])) { heap = [EventHeap new]; stats = [NSMutableDictionary new]; xs[0] = 0x330e; xs[1] = 42; } return self; } - (void)dealloc { [heap release]; [stats release]; [super dealloc]; }
- (double)now { return now; } - (double)uniform { unsigned long long x = xs[0] | (unsigned long long)xs[1] << 16 | (unsigned long long)xs[2] << 32; x = (x * 0x5DEECE66DULL + 0xB) & 0xFFFFFFFFFFFFULL; xs[0] = x; xs[1] = x >> 16; xs[2] = x >> 32; return ldexp((double)x, -48); }
- (double)exponential:(double)mean { return -mean * log(1 - [self uniform]); } - (int)between:(int)a and:(int)b { return a + (int)([self uniform] * (b - a + 1)); }
- (void)after:(double)dt tell:(id)o do:(SEL)a with:(id)p { [heap push:[Event eventAt:now + dt target:o action:a payload:p]]; }
- (void)runUntil:(double)t { NSAutoreleasePool *pool = [[NSAutoreleasePool alloc] init]; Event *e; unsigned k = 0; while ((e = [heap pop])) { if ([e time] > t) { [heap push:e]; break; } now = [e time]; [e fireIn:self]; if (++k % 16 == 0) { [pool release]; pool = [[NSAutoreleasePool alloc] init]; } } now = t; [pool release]; }
- (void)record:(NSString *)k value:(double)v { Stat *s = [stats objectForKey:k]; if (!s) { s = [[Stat alloc] init]; [stats setObject:s forKey:k]; [s release]; } [s add:v]; } - (NSDictionary *)stats { return stats; }
@end
