#include "Owner.h"
#include "Animal.h"
static int count = 100;
#ifdef LIMIT
#error LIMIT is Animal.m's own
#endif
#define LIMIT 9
static NSString *helper(int n) { return [NSString stringWithFormat:@"<%d of %d>", n, LIMIT]; }
@implementation Owner { NSMutableArray *_list; }
- (instancetype)init { if ((self = [super init])) _list = [NSMutableArray new]; return self; }
- (NSArray *)pets { return [_list copy]; }
- (void)adopt:(Animal *)a { a.owner = self; [_list addObject:a]; count++; int (^f)(void) = ^{ int count = 1; return count; }; NSLog(@"%@ %d %d", helper(count), f(), (int)_list.count); }
- (void)dealloc { NSLog(@"owner gone"); }
@end
