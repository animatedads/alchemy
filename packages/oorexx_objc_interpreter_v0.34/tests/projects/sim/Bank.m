#import "Bank.h"
@implementation Customer @end
@implementation Teller + (Class)tellerClassFor:(NSString *)kind { Class c = NSClassFromString([kind stringByAppendingString:@"Teller"]); return [c isSubclassOfClass:[Teller class]] ? c : [Teller class]; }
- (id)initWithName:(NSString *)n mean:(double)m { if ((self = [super init])) { name = [n copy]; meanService = m; } return self; } - (void)dealloc { [name release]; [super dealloc]; } - (BOOL)busy { return busy; } - (void)setBusy:(BOOL)b { busy = b; } - (NSString *)name { return name; } - (double)serviceTimeIn:(Simulation *)s { return [s exponential:meanService]; } @end
@implementation ManagerTeller - (double)serviceTimeIn:(Simulation *)s { return 0.5 + [super serviceTimeIn:s] / 2; } @end
@implementation Bank
- (id)init { if ((self = [super init])) { line = [[NSMutableArray alloc] init]; tellers = [[NSMutableArray alloc] init]; } return self; } - (void)dealloc { [line release]; [tellers release]; [super dealloc]; } - (void)hire:(Teller *)t { [tellers addObject:t]; }
- (void)open:(Simulation *)s with:(id)nothing { Customer *c = [[[Customer alloc] init] autorelease]; c->arrived = [s now]; c->number = ++seen; if ([line count] >= 4) { lost++; } else [line addObject:c]; [s record:@"queue" value:[line count]]; [self serve:s]; [s after:[s exponential:1.0] tell:self do:_cmd with:nil]; }
- (void)serve:(Simulation *)s { NSEnumerator *e = [tellers objectEnumerator]; Teller *t; while ((t = [e nextObject]) && [line count]) { if ([t busy]) continue; Customer *c = [[line objectAtIndex:0] retain]; [line removeObjectAtIndex:0]; [t setBusy:YES]; [s record:@"wait" value:[s now] - c->arrived]; double d = [t serviceTimeIn:s]; [s record:[t name] value:d]; [s after:d tell:self do:@selector(done:with:) with:[NSArray arrayWithObjects:t, c, nil]]; [c release]; } }
- (void)done:(Simulation *)s with:(NSArray *)p { Teller *t = [p objectAtIndex:0]; [t setBusy:NO]; served++; [s record:@"total" value:[s now] - ((Customer *)[p lastObject])->arrived]; [self serve:s]; }
- (NSString *)summary { return [NSString stringWithFormat:@"seen %d served %d lost %d waiting %lu", seen, served, lost, (unsigned long)[line count]]; }
@end
