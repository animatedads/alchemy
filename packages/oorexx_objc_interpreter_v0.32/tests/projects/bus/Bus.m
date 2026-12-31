#import "Bus.h"
@interface BusEntry : NSObject
@property (nonatomic, weak) id owner; @property (nonatomic, copy) BusHandler handler; @property (nonatomic, copy) NSString *name;
@end
@implementation BusEntry @end
static Bus *instance;
@implementation Bus { NSMutableArray<BusEntry *> *_entries; }
+ (void)initialize { if (self == [Bus class]) instance = [self new]; }
+ (instancetype)main { return instance; }
- (instancetype)init { if (self = [super init]) _entries = [NSMutableArray new]; return self; }
- (id)on:(NSString *)n owner:(id)o do:(BusHandler)h { BusEntry *e = [BusEntry new]; e.owner = o; e.handler = h; e.name = n; [_entries addObject:e]; return e; }
- (NSUInteger)post:(NSString *)n from:(id)s info:(NSDictionary *)i {
  [_entries filterUsingPredicate:[NSPredicate predicateWithBlock:^BOOL(BusEntry *e, id b) { return e.owner != nil; }]];
  NSUInteger k = 0; for (BusEntry *e in [_entries copy]) if ([e.name isEqualToString:n]) { e.handler(s, i ?: @{}); k++; } return k;
}
- (void)off:(id)t { [_entries removeObjectIdenticalTo:t]; }
@end
