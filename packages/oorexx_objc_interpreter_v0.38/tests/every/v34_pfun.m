#import <Foundation/Foundation.h>
@interface K : NSObject { int n; } - (id)initWith: (int)x; @end
@implementation K - (id)initWith: (int)x { if ((self = [super init])) n = x; return self; }
- (BOOL)isEqual: (id)o { return [o isKindOfClass: [K class]] && ((K *)o)->n == n; }
- (NSUInteger)hash { return n; } @end
int main(void) {
  @autoreleasepool {
    NSPointerFunctions *eq = [NSPointerFunctions pointerFunctionsWithOptions: NSPointerFunctionsStrongMemory | NSPointerFunctionsObjectPersonality];
    NSPointerFunctions *id_ = [[NSPointerFunctions alloc] initWithOptions: NSPointerFunctionsStrongMemory | NSPointerFunctionsObjectPointerPersonality];
    K *a = [[K alloc] initWith: 1], *b = [[K alloc] initWith: 1];
    NSHashTable *h = [[NSHashTable alloc] initWithPointerFunctions: eq capacity: 4];
    [h addObject: a]; [h addObject: b];
    NSHashTable *j = [[NSHashTable alloc] initWithPointerFunctions: id_ capacity: 4];
    [j addObject: a]; [j addObject: b];
    printf("%lu %lu\n", (unsigned long)[h count], (unsigned long)[j count]);
    NSMapTable *m = [[NSMapTable alloc] initWithKeyPointerFunctions: eq valuePointerFunctions: eq capacity: 0];
    [m setObject: @"one" forKey: @"k"];
    printf("%s %lu\n", [[m objectForKey: @"k"] UTF8String], (unsigned long)[m count]);
    NSMapTable *n = [[NSMapTable alloc] initWithKeyPointerFunctions: id_ valuePointerFunctions: eq capacity: 0];
    [n setObject: @"x" forKey: a];
    printf("%d %d\n", [n objectForKey: a] != nil, [n objectForKey: b] != nil);
    NSPointerArray *p = [[NSPointerArray alloc] initWithPointerFunctions: eq];
    [p addPointer: (__bridge void *)a]; [p addPointer: NULL];
    printf("%lu %d\n", (unsigned long)[p count], [p pointerAtIndex: 0] == (__bridge void *)a);
    printf("%d\n", [eq isKindOfClass: [NSPointerFunctions class]]);
  }
  return 0;
}
