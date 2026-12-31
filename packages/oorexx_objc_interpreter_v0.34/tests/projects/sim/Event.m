#import "Event.h"
#include <stdlib.h>
static unsigned long serials;
@implementation Event
+ (id)eventAt:(double)t target:(id)o action:(SEL)a payload:(id)p { Event *e = [[Event alloc] init]; e->time = t; e->target = [o retain]; e->action = a; e->payload = [p retain]; e->serial = serials++; return [e autorelease]; }
- (void)dealloc { [target release]; [payload release]; [super dealloc]; }
- (double)time { return time; }
- (NSComparisonResult)compare:(Event *)o { if (time != o->time) return time < o->time ? NSOrderedAscending : NSOrderedDescending; return serial < o->serial ? NSOrderedAscending : serial > o->serial ? NSOrderedDescending : NSOrderedSame; }
- (void)fireIn:(Simulation *)s { IMP m = [target methodForSelector:action]; ((void (*)(id, SEL, id, id))m)(target, action, s, payload); }
@end
@implementation EventHeap
- (void)dealloc { while (count) [slots[--count] release]; free(slots); [super dealloc]; }
- (void)push:(Event *)e { unsigned i; if (count == room) { room = room ? room * 2 : 4; slots = realloc(slots, room * sizeof *slots); } for (i = count++; i && [e compare:slots[(i - 1) / 2]] == NSOrderedAscending; i = (i - 1) / 2) slots[i] = slots[(i - 1) / 2]; slots[i] = [e retain]; }
- (Event *)pop { Event *top, *last; unsigned i = 0, k; if (!count) return nil; top = slots[0]; last = slots[--count]; while ((k = 2 * i + 1) < count) { if (k + 1 < count && [slots[k + 1] compare:slots[k]] < 0) k++; if ([last compare:slots[k]] <= 0) break; slots[i] = slots[k]; i = k; } slots[i] = last; return [top autorelease]; }
- (unsigned)count { return count; }
@end
