// -fno-objc-arc
#import <Foundation/Foundation.h>
@interface One : NSObject <NSCoding> + (id)one; @end
static One *theOne; @implementation One + (id)one { if (!theOne) theOne = [[One alloc] init]; return theOne; } - (void)encodeWithCoder:(NSCoder *)c {} - (id)initWithCoder:(NSCoder *)c { [self release]; return [theOne retain]; } - (void)dealloc { puts("one gone"); [super dealloc]; } @end
@interface R : NSObject <NSCoding> { @public R *next; int n; } @end
@implementation R - (void)encodeWithCoder:(NSCoder *)c { [c encodeInt:n forKey:@"n"]; [c encodeObject:next forKey:@"x"]; } - (id)initWithCoder:(NSCoder *)c { if ((self = [super init])) { n = [c decodeIntForKey:@"n"]; next = [[c decodeObjectForKey:@"x"] retain]; } return self; } - (id)awakeAfterUsingCoder:(NSCoder *)c { n += 10; return self; } - (void)dealloc { printf("r%d ", n); [next release]; [super dealloc]; } @end
int main(void) { NSAutoreleasePool *p = [NSAutoreleasePool new]; NSArray *a = [NSArray arrayWithObjects:[One one], @"s", [One one], nil]; NSArray *b = [NSKeyedUnarchiver unarchiveObjectWithData:[NSKeyedArchiver archivedDataWithRootObject:a]]; printf("%d\n", [b objectAtIndex:0] == theOne);
R *r = [R new], *s = [R new]; r->n = 1; s->n = 2; r->next = [s retain]; R *t = [NSKeyedUnarchiver unarchiveObjectWithData:[NSKeyedArchiver archivedDataWithRootObject:r]]; printf("%d %d\n", t->n, t->next->n); [r release]; [s release]; [p release]; puts(""); [theOne release]; return 0; }
