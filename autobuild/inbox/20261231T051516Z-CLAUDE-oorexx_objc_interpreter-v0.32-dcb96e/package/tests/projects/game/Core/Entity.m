#import "Entity.h"
#import "World.h"
@interface Entity () @property (nonatomic, readwrite) Trait traits; @end
@implementation Item + (instancetype)itemWithTitle:(NSString *)t power:(NSInteger)p { Item *i = [self new]; i->_title = [t copy]; i->_power = p; return i; } - (NSString *)description { return [NSString stringWithFormat:@"%@+%ld", _title, (long)_power]; } @end
@implementation Entity { NSMutableArray<Item *> *_bag; }
- (instancetype)initWithName:(NSString *)name health:(NSInteger)h traits:(Trait)t { if ((self = [super init])) { _name = [name copy]; _health = h; _traits = t; _bag = [NSMutableArray new]; } return self; }
- (NSArray<Item *> *)bag { return [_bag copy]; }
- (NSInteger)speed { return 10; }
- (BOOL)isAlive { return self.health > 0; }
- (NSInteger)power { return 1 + [[_bag valueForKeyPath:@"@sum.power"] integerValue]; }
- (Outcome)strike:(Entity *)other { NSInteger p = [self power]; if ([self.world roll:20] + p < 8) return OutcomeMiss; other.health -= p; return other.isAlive ? OutcomeHit : OutcomeKill; }
- (void)take:(Item *)item { [_bag addObject:item]; }
- (void)actIn:(World *)world { [NSException raise:NSInternalInconsistencyException format:@"%@ does nothing", self.class]; }
@end
static bool walk(uint8_t c, void *info) { Trait t = *(Trait *)info; return c != '#' && (c != '~' || (t & TraitFlies)); }
static void stepTo(Entity *e, World *w, point_t goal) { point_t way[64]; Trait t = e.traits; int n = grid_path(w.map, e.at, goal, walk, &t, way, 64); if (n <= 0) { [w tell:@"%@ finds no way", e.name]; return; } Entity *there = [w entityAt:way[0]]; if (there) { static NSString *const words[] = { @"misses", @"hits", @"kills" }; if (there.traits == e.traits) return; [w tell:@"%@ %@ %@", e.name, words[[e strike:there]], there.name]; } else e.at = way[0]; }
@implementation Hero
- (NSInteger)speed { return 12; }
- (void)actIn:(World *)w { NSString *o = self.orders.firstObject; if (!o) return; if ([o isEqualToString:@"wait"]) { [self.orders removeObjectAtIndex:0]; return; } NSArray<NSString *> *p = [[o substringFromIndex:1] componentsSeparatedByString:@","]; point_t goal = { p[0].intValue, p[1].intValue }; if (point_same(goal, self.at)) { [self.orders removeObjectAtIndex:0]; [self actIn:w]; return; } stepTo(self, w, goal); Item *i = [w pickUpAt:self.at]; if (i) { [self take:i]; [w tell:@"%@ takes %@", self.name, i]; } }
@end
@implementation Monster
- (NSInteger)speed { return self.traits & TraitFlies ? 15 : 8; }
- (void)actIn:(World *)w { Entity *h = w.hero; if (!h.isAlive || !grid_sees(w.map, self.at, h.at)) return; stepTo(self, w, h.at); }
@end
