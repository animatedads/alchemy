// -fno-objc-arc   Address book, 2006 style: delegates, informal protocols, coder, sorting functions, undo by hand
#import <Foundation/Foundation.h>
@class ABPerson;
@interface ABBook : NSObject <NSCoding>
{
    NSMutableArray *people;
    NSMutableDictionary *index;
    id delegate;       /* not retained */
    NSMutableArray *undoStack;
}
+ (ABBook *)sharedBook;
- (void)addPerson:(ABPerson *)p;
- (void)removePerson:(ABPerson *)p;
- (NSArray *)peopleMatching:(NSString *)s;
- (void)undo;
- (void)setDelegate:(id)d;
- (id)delegate;
- (NSEnumerator *)personEnumerator;
- (unsigned)count;
@end
@interface NSObject (ABBookDelegate)
- (BOOL)book:(ABBook *)b shouldAddPerson:(ABPerson *)p;
- (void)bookDidChange:(NSNotification *)n;
@end
NSString *ABBookDidChangeNotification = @"ABBookDidChange";
@interface ABPerson : NSObject <NSCoding, NSCopying>
{
    NSString *first, *last;
    NSMutableSet *phones;
    int age;
}
+ (id)personWithFirst:(NSString *)f last:(NSString *)l age:(int)a;
- (NSString *)first; - (void)setFirst:(NSString *)f;
- (NSString *)last; - (void)setLast:(NSString *)l;
- (int)age; - (void)setAge:(int)a;
- (NSString *)fullName;
- (void)addPhone:(NSString *)p;
- (NSSet *)phones;
@end
@implementation ABPerson
+ (void)initialize { if (self == [ABPerson class]) [self setVersion:3]; }
+ (id)personWithFirst:(NSString *)f last:(NSString *)l age:(int)a
{
    ABPerson *p = [[self alloc] init];
    [p setFirst:f]; [p setLast:l]; [p setAge:a];
    return [p autorelease];
}
- (id)init { if (self = [super init]) phones = [[NSMutableSet alloc] init]; return self; }
- (void)dealloc { [first release]; [last release]; [phones release]; [super dealloc]; }
- (NSString *)first { return first; }
- (void)setFirst:(NSString *)f { [f retain]; [first release]; first = f; }
- (NSString *)last { return [[last retain] autorelease]; }
- (void)setLast:(NSString *)l { if (last != l) { [last autorelease]; last = [l copy]; } }
- (int)age { return age; }
- (void)setAge:(int)a { age = a; }
- (NSString *)fullName { return [NSString stringWithFormat:@"%@ %@", first, last]; }
- (void)addPhone:(NSString *)p { [phones addObject:p]; }
- (NSSet *)phones { return phones; }
- (BOOL)isEqual:(id)o { return [o isKindOfClass:[ABPerson class]] && [[self fullName] isEqualToString:[o fullName]]; }
- (unsigned long)hash { return [[self fullName] hash]; }
- (id)copyWithZone:(NSZone *)z
{
    ABPerson *p = NSCopyObject(self, 0, z);
    p->first = [first copyWithZone:z]; p->last = [last copyWithZone:z]; p->phones = [phones mutableCopyWithZone:z];
    return p;
}
- (void)encodeWithCoder:(NSCoder *)c { [c encodeObject:first forKey:@"f"]; [c encodeObject:last forKey:@"l"]; [c encodeInt:age forKey:@"a"]; [c encodeObject:phones forKey:@"p"]; }
- (id)initWithCoder:(NSCoder *)c
{
    self = [super init];
    first = [[c decodeObjectForKey:@"f"] retain]; last = [[c decodeObjectForKey:@"l"] retain];
    age = [c decodeIntForKey:@"a"]; phones = [[c decodeObjectForKey:@"p"] mutableCopy];
    return self;
}
- (NSString *)description { return [NSString stringWithFormat:@"<%@ %d %lu>", [self fullName], age, (unsigned long)[phones count]]; }
@end
static NSInteger byLast(id a, id b, void *ctx) { NSInteger r = [[a last] caseInsensitiveCompare:[b last]]; if (r == NSOrderedSame) r = [[a first] compare:[b first]]; return *(BOOL *)ctx ? -r : r; }
@implementation ABBook
static ABBook *shared = nil;
+ (ABBook *)sharedBook { @synchronized (self) { if (!shared) shared = [[self alloc] init]; } return shared; }
- (id)init { if ((self = [super init])) { people = [NSMutableArray new]; index = [NSMutableDictionary new]; undoStack = [NSMutableArray new]; } return self; }
- (void)dealloc { delegate = nil; [people release]; [index release]; [undoStack release]; [super dealloc]; }
- (void)setDelegate:(id)d
{
    NSNotificationCenter *nc = [NSNotificationCenter defaultCenter];
    if (delegate) [nc removeObserver:delegate name:ABBookDidChangeNotification object:self];
    delegate = d;
    if ([delegate respondsToSelector:@selector(bookDidChange:)]) [nc addObserver:delegate selector:@selector(bookDidChange:) name:ABBookDidChangeNotification object:self];
}
- (id)delegate { return delegate; }
- (void)changed:(NSString *)what who:(ABPerson *)p { [[NSNotificationCenter defaultCenter] postNotificationName:ABBookDidChangeNotification object:self userInfo:[NSDictionary dictionaryWithObjectsAndKeys:what, @"what", p, @"person", nil]]; }
- (void)push:(SEL)s with:(id)arg { NSInvocation *i = [NSInvocation invocationWithMethodSignature:[self methodSignatureForSelector:s]]; [i setTarget:self]; [i setSelector:s]; [i setArgument:&arg atIndex:2]; [i retainArguments]; [undoStack addObject:i]; }
- (void)addPerson:(ABPerson *)p
{
    if ([delegate respondsToSelector:@selector(book:shouldAddPerson:)] && ![delegate book:self shouldAddPerson:p]) return;
    [people addObject:p]; [index setObject:p forKey:[p fullName]]; [self push:@selector(removePerson:) with:p]; [self changed:@"add" who:p];
}
- (void)removePerson:(ABPerson *)p { [p retain]; [people removeObjectIdenticalTo:p]; [index removeObjectForKey:[p fullName]]; [self push:@selector(addPerson:) with:p]; [self changed:@"remove" who:p]; [p release]; }
- (void)undo { if ([undoStack count] == 0) return; NSInvocation *i = [[undoStack lastObject] retain]; [undoStack removeLastObject]; [i invoke]; [undoStack removeLastObject]; [i release]; }
- (NSArray *)peopleMatching:(NSString *)s { NSMutableArray *r = [NSMutableArray array]; NSEnumerator *e = [self personEnumerator]; ABPerson *p; while ((p = [e nextObject])) if ([[p fullName] rangeOfString:s options:NSCaseInsensitiveSearch].location != NSNotFound) [r addObject:p]; return r; }
- (NSEnumerator *)personEnumerator { BOOL rev = NO; return [[people sortedArrayUsingFunction:byLast context:&rev] objectEnumerator]; }
- (unsigned)count { return [people count]; }
- (void)encodeWithCoder:(NSCoder *)c { [c encodeObject:people forKey:@"people"]; }
- (id)initWithCoder:(NSCoder *)c { if ((self = [self init])) { [people addObjectsFromArray:[c decodeObjectForKey:@"people"]]; NSEnumerator *e = [people objectEnumerator]; id p; while (p = [e nextObject]) [index setObject:p forKey:[p fullName]]; } return self; }
@end
@interface Controller : NSObject { int changes; NSMutableString *log; } - (NSString *)log; @end
@implementation Controller
- (id)init { [super init]; log = [[NSMutableString alloc] initWithString:@""]; return self; }
- (void)dealloc { [log release]; [super dealloc]; }
- (BOOL)book:(ABBook *)b shouldAddPerson:(ABPerson *)p { return [p age] >= 18; }
- (void)bookDidChange:(NSNotification *)n { changes++; [log appendFormat:@"%d:%@ %@;", changes, [[n userInfo] objectForKey:@"what"], [[[n userInfo] objectForKey:@"person"] first]]; }
- (NSString *)log { return log; }
@end
int main(int argc, const char *argv[])
{
    NSAutoreleasePool *pool = [[NSAutoreleasePool alloc] init];
    ABBook *b = [ABBook sharedBook]; Controller *c = [[Controller alloc] init]; [b setDelegate:c];
    static struct { char *f, *l; int a; } data[] = { { "Ann", "Zed", 30 }, { "Bob", "young", 40 }, { "Cid", "Young", 17 }, { "Dee", "Abel", 55 }, { "Al", "Young", 22 }, { 0 } }, *d;
    for (d = data; d->f; d++) [b addPerson:[ABPerson personWithFirst:[NSString stringWithUTF8String:d->f] last:[NSString stringWithCString:d->l encoding:NSASCIIStringEncoding] age:d->a]];
    printf("%u\n", [b count]); NSEnumerator *e = [b personEnumerator]; id p; while (p = [e nextObject]) printf("%s\n", [[p description] UTF8String]);
    ABPerson *bob = [[b peopleMatching:@"BOB"] objectAtIndex:0]; [bob addPhone:@"555"]; ABPerson *copy = [bob copy]; [copy addPhone:@"556"]; [copy setFirst:@"Rob"]; printf("%s %s %d\n", [[bob description] UTF8String], [[copy description] UTF8String], [bob isEqual:copy]); [copy release];
    [b removePerson:bob]; printf("%u ", [b count]); [b undo]; printf("%u ", [b count]); [b undo]; printf("%u\n", [b count]);
    NSString *path = [NSTemporaryDirectory() stringByAppendingPathComponent:@"book.plist"]; printf("%d\n", [NSKeyedArchiver archiveRootObject:b toFile:path]); ABBook *b2 = [[NSKeyedUnarchiver unarchiveObjectWithFile:path] retain]; printf("%u %s %ld\n", [b2 count], [[[b2 peopleMatching:@"dee"] description] isEqual:[[b peopleMatching:@"dee"] description]] ? "same" : "other", (long)[ABPerson version]); [b2 release]; [[NSFileManager defaultManager] removeItemAtPath:path error:NULL];
    printf("%s\n", [[c log] UTF8String]); [b setDelegate:nil]; [c release]; [pool release]; [shared release]; return 0;
}
