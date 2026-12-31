#import <Foundation/Foundation.h>
@interface N : NSObject
@property (strong) N *next; @property (weak) N *prev; @property (copy) NSString *tag;
+ (N *)tag:(NSString *)t;
@end
@implementation N
+ (N *)tag:(NSString *)t { N *n = [[N alloc] init]; n.tag = t; return n; }
- (void)dealloc { printf("-%s ", [_tag UTF8String]); }
@end
N *make(NSString *t) { N *n = [N tag:t]; return n; }
void take(N *n) { n = nil; printf("taken "); }
int main() {
  @autoreleasepool {
    { N *a = [[N alloc] init]; a.tag = @"a"; N *b = [[N alloc] init]; b.tag = @"b"; a.next = b; b.prev = a; printf("scope "); }
    printf("\n");
    N *c = [[N alloc] init]; c.tag = @"c"; __weak N *w = c; printf("%d ", w != nil); take(c); c = nil; printf("%d\n", w == nil);
    N *d = [[N alloc] init]; d.tag = @"d"; N *e = [[N alloc] init]; e.tag = @"e"; d = e; printf("swapped "); e = nil; printf("still %s\n", [d.tag UTF8String]);
    NSMutableArray *arr = [[NSMutableArray alloc] init]; { N *f = [[N alloc] init]; f.tag = @"f"; [arr addObject:f]; } printf("in array "); [arr removeAllObjects]; printf("emptied\n");
    N *h = [[N alloc] init]; h.tag = @"h"; N *i = [[N alloc] init]; i.tag = @"i"; N *j = [[N alloc] init]; j.tag = @"j"; h.next = i; i.next = j; j = nil; i = nil; h = nil; printf("chain\n");
    N *k = [[N alloc] init]; k.tag = @"k"; void (^b)(void) = ^{ printf("k is %s ", [k.tag UTF8String]); }; k = nil; b(); b = nil; printf("block gone\n");
    d = nil;
  }
  printf("\nend\n");
}
