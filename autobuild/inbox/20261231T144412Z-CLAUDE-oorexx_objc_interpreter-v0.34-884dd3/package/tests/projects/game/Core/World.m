#import "World.h"
@implementation World { NSMutableArray<Entity *> *_all; NSMutableDictionary<NSNumber *, Item *> *_floor; NSMapTable<Entity *, NSNumber *> *_energy; uint32_t _seed; }
- (instancetype)initWithRows:(NSArray<NSString *> *)rows seed:(uint32_t)seed error:(NSError *__autoreleasing *)error {
    if (!(self = [super init])) return nil;
    NSUInteger w = rows.firstObject.length; NSIndexSet *bad = [rows indexesOfObjectsPassingTest:^BOOL(NSString *r, NSUInteger i, BOOL *stop) { return r.length != w; }];
    if (bad.count || !w) { if (error) *error = [NSError errorWithDomain:@"World" code:(NSInteger)bad.firstIndex userInfo:@{ NSLocalizedDescriptionKey: @"rows differ" }]; return nil; }
    _seed = seed; _all = [NSMutableArray array]; _floor = [NSMutableDictionary dictionary]; _energy = [NSMapTable strongToStrongObjectsMapTable];
    NSMutableString *plain = [NSMutableString string];
    [rows enumerateObjectsUsingBlock:^(NSString *r, NSUInteger y, BOOL *stop) { for (NSUInteger x = 0; x < w; x++) { unichar c = [r characterAtIndex:x]; Entity *e = nil; switch (c) { case '@': e = self->_hero = [[Hero alloc] initWithName:@"Ada" health:12 traits:TraitGreedy]; break; case 'g': e = [[Monster alloc] initWithName:@"goblin" health:3 traits:TraitHostile]; break; case 'b': e = [[Monster alloc] initWithName:@"bat" health:1 traits:TraitHostile | TraitFlies]; break; case '!': self->_floor[@(y * w + x)] = [Item itemWithTitle:@"sword" power:3]; break; case '#': case '~': case '.': break; default: c = '#'; } if (e) { e.at = (point_t){ (int)x, (int)y }; e.world = self; [self->_all addObject:e]; } [plain appendFormat:@"%c", (e || c == '!') ? '.' : c]; } }];
    _map = grid_new((int)w, (int)rows.count, plain.UTF8String); return self;
}
- (void)dealloc { grid_free(_map); }
- (int)roll:(int)sides { _seed = _seed * 1103515245u + 12345u; return (int)(_seed >> 16 & 0x7fff) % sides + 1; }
- (void)tell:(NSString *)format, ... { if (!self.listener) return; va_list l; va_start(l, format); NSString *s = [[NSString alloc] initWithFormat:format arguments:l]; va_end(l); self.listener([NSString stringWithFormat:@"%2lu %@", (unsigned long)_turn, s]); }
- (NSArray<Entity *> *)living { return [_all filteredArrayUsingPredicate:[NSPredicate predicateWithFormat:@"alive == YES"]]; }
- (Entity *)entityAt:(point_t)p { for (Entity *e in self.living) if (point_same(e.at, p)) return e; return nil; }
- (Item *)pickUpAt:(point_t)p { NSNumber *k = @(p.y * _map->w + p.x); Item *i = _floor[k]; _floor[k] = nil; return i; }
- (BOOL)tick { _turn++; for (Entity *e in self.living) { if (!e.isAlive) continue; NSInteger n = [[_energy objectForKey:e] integerValue] + e.speed; for (; n >= 10; n -= 10) [e actIn:self]; [_energy setObject:@(n) forKey:e]; } [_all filterUsingPredicate:[NSPredicate predicateWithBlock:^BOOL(Entity *e, NSDictionary *b) { if (!e.isAlive) [self->_energy removeObjectForKey:e]; return e.isAlive || e == self->_hero; }]]; return self.hero.isAlive && self.hero.orders.count > 0; }
@end
