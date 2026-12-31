#import <Foundation/Foundation.h>
@interface M : NSObject { NSMutableArray *own; NSMutableArray *bare; NSMutableSet *_tags; } @property (strong) NSArray *items; @property (strong) NSString *URL; @end
@implementation M
- (id)init { if ((self = [super init])) { own = [NSMutableArray new]; bare = [NSMutableArray new]; _tags = [NSMutableSet new]; _items = @[]; } return self; }
- (NSArray *)rows { return own; }
- (void)insertObject:(id)x inRowsAtIndex:(NSUInteger)i { printf("insert at %lu\n", (unsigned long)i); [own insertObject:x atIndex:i]; }
- (void)removeObjectFromRowsAtIndex:(NSUInteger)i { printf("remove at %lu\n", (unsigned long)i); [own removeObjectAtIndex:i]; }
- (NSSet *)tags { return _tags; }
- (void)addTagsObject:(id)x { [_tags addObject:x]; }
- (void)removeTagsObject:(id)x { [_tags removeObject:x]; }
@end
@interface W : NSObject @end
@implementation W
static void show(const char *n, id x) { if (!x) return; if ([x isKindOfClass:[NSSet class]]) x = [x allObjects]; if ([x isKindOfClass:[NSArray class]]) printf(" %s (%s)", n, [x componentsJoinedByString:@","].UTF8String); else printf(" %s %s", n, [x description].UTF8String); }
- (void)observeValueForKeyPath:(NSString *)k ofObject:(id)o change:(NSDictionary *)c context:(void *)x {
 printf("%s kind %d", k.UTF8String, [c[NSKeyValueChangeKindKey] intValue]); show("old", c[NSKeyValueChangeOldKey]); show("new", c[NSKeyValueChangeNewKey]); NSIndexSet *s = c[NSKeyValueChangeIndexesKey]; if (s) printf(" at %lu+%lu", (unsigned long)s.firstIndex, (unsigned long)s.count); printf("\n"); }
@end
int main(void) { @autoreleasepool {
 M *m = [M new]; W *w = [W new]; NSArray *keys = @[@"items", @"rows", @"bare", @"tags", @"URL"];
 for (NSString *k in keys) [m addObserver:w forKeyPath:k options:3 context:NULL];
 for (NSString *k in @[@"items", @"rows", @"bare"]) {
  NSMutableArray *a = [m mutableArrayValueForKey:k]; [a addObject:@"a"]; [a insertObject:@"b" atIndex:0]; [a replaceObjectAtIndex:1 withObject:@"c"]; [a removeObjectAtIndex:0]; [a addObject:@"d"]; [a removeLastObject]; printf("%s\n", [[m valueForKey:k] componentsJoinedByString:@","].UTF8String);
 }
 [m insertObject:@"z" inRowsAtIndex:1]; [m addTagsObject:@"red"]; [m addTagsObject:@"red"]; [m removeTagsObject:@"red"]; m.URL = @"here";
 for (NSString *k in keys) [m removeObserver:w forKeyPath:k];
} return 0; }
