// Manual reference counting; build with -fno-objc-arc
#import <Foundation/Foundation.h>

@interface TreeNode : NSObject {
@private
    id _key;
    id _value;
@public
    TreeNode *left, *right;
    int height;
}
- (id)initWithKey:(id)key value:(id)value;
- (id)key;
- (id)value;
- (void)setValue:(id)value;
@end

@implementation TreeNode
- (id)initWithKey:(id)key value:(id)value
{
    if ((self = [super init]) != nil) {
        _key = [key copy];
        _value = [value retain];
        height = 1;
    }
    return self;
}
- (void)dealloc
{
    [_key release];
    [_value release];
    [left release];
    [right release];
    [super dealloc];
}
- (id)key { return _key; }
- (id)value { return [[_value retain] autorelease]; }
- (void)setValue:(id)value
{
    if (value != _value) {
        id old = _value;
        _value = [value retain];
        [old release];
    }
}
@end

static int H(TreeNode *n) { return n ? n->height : 0; }
static void Fix(TreeNode *n) { n->height = MAX(H(n->left), H(n->right)) + 1; }
static TreeNode *RotateRight(TreeNode *y) { TreeNode *x = y->left; y->left = x->right; x->right = y; Fix(y); Fix(x); return x; }
static TreeNode *RotateLeft(TreeNode *x) { TreeNode *y = x->right; x->right = y->left; y->left = x; Fix(x); Fix(y); return y; }

@interface AVLTree : NSObject <NSCopying> {
    TreeNode *_root;
    unsigned _count;
    SEL _cmp;
}
+ (id)tree;
- (id)initWithSelector:(SEL)cmp;
- (void)setObject:(id)value forKey:(id)key;
- (id)objectForKey:(id)key;
- (unsigned)count;
- (int)height;
- (NSEnumerator *)keyEnumerator;
@end

@interface AVLEnumerator : NSEnumerator {
    NSMutableArray *_stack;
    AVLTree *_tree;
}
- (id)initWithTree:(AVLTree *)tree root:(TreeNode *)root;
@end

@implementation AVLEnumerator
- (void)push:(TreeNode *)n { for (; n; n = n->left) [_stack addObject:n]; }
- (id)initWithTree:(AVLTree *)tree root:(TreeNode *)root
{
    self = [super init];
    if (self) {
        _stack = [[NSMutableArray alloc] init];
        _tree = [tree retain];
        [self push:root];
    }
    return self;
}
- (id)nextObject
{
    TreeNode *n = [[[_stack lastObject] retain] autorelease];
    if (!n) return nil;
    [_stack removeLastObject];
    [self push:n->right];
    return [n key];
}
- (void)dealloc { [_stack release]; [_tree release]; [super dealloc]; }
@end

@implementation AVLTree
+ (id)tree { return [[[self alloc] initWithSelector:@selector(compare:)] autorelease]; }
- (id)initWithSelector:(SEL)cmp { if ((self = [super init])) _cmp = cmp; return self; }
- (TreeNode *)insert:(TreeNode *)n key:(id)key value:(id)value
{
    if (n == nil) { _count++; return [[TreeNode alloc] initWithKey:key value:value]; }
    NSComparisonResult c = (NSComparisonResult)(NSInteger)[key performSelector:_cmp withObject:[n key]];
    if (c == NSOrderedSame) { [n setValue:value]; return n; }
    if (c == NSOrderedAscending) n->left = [self insert:n->left key:key value:value];
    else n->right = [self insert:n->right key:key value:value];
    Fix(n);
    int b = H(n->left) - H(n->right);
    if (b > 1) { if (H(n->left->left) < H(n->left->right)) n->left = RotateLeft(n->left); return RotateRight(n); }
    if (b < -1) { if (H(n->right->right) < H(n->right->left)) n->right = RotateRight(n->right); return RotateLeft(n); }
    return n;
}
- (void)setObject:(id)value forKey:(id)key { _root = [self insert:_root key:key value:value]; }
- (id)objectForKey:(id)key
{
    TreeNode *n = _root;
    while (n) {
        NSComparisonResult c = ((NSComparisonResult (*)(id, SEL, id))[key methodForSelector:_cmp])(key, _cmp, [n key]);
        if (c == NSOrderedSame) return [n value];
        n = c < 0 ? n->left : n->right;
    }
    return nil;
}
- (unsigned)count { return _count; }
- (int)height { return H(_root); }
- (NSEnumerator *)keyEnumerator { return [[[AVLEnumerator alloc] initWithTree:self root:_root] autorelease]; }
- (id)copyWithZone:(NSZone *)zone
{
    AVLTree *t = [[[self class] allocWithZone:zone] initWithSelector:_cmp];
    NSEnumerator *e = [self keyEnumerator];
    id k;
    while ((k = [e nextObject])) [t setObject:[self objectForKey:k] forKey:k];
    return t;
}
- (NSString *)description
{
    NSMutableString *s = [NSMutableString stringWithString:@"{"];
    NSEnumerator *e = [self keyEnumerator];
    id k;
    BOOL first = YES;
    while ((k = [e nextObject]) != nil) { [s appendFormat:@"%@%@=%@", first ? @"" : @", ", k, [self objectForKey:k]]; first = NO; }
    [s appendString:@"}"];
    return s;
}
- (void)dealloc { [_root release]; [super dealloc]; }
@end

int main(int argc, const char *argv[])
{
    NSAutoreleasePool *pool = [[NSAutoreleasePool alloc] init];
    AVLTree *t = [AVLTree tree];
    int i;
    for (i = 1; i <= 20; i++) {
        NSAutoreleasePool *inner = [[NSAutoreleasePool alloc] init];
        [t setObject:[NSString stringWithFormat:@"v%d", i * i % 7] forKey:[NSNumber numberWithInt:(i * 7) % 23]];
        [inner release];
    }
    printf("%u keys, height %d\n", [t count], [t height]);
    printf("%s\n", [[t description] UTF8String]);
    AVLTree *words = [[AVLTree alloc] initWithSelector:@selector(caseInsensitiveCompare:)];
    NSArray *list = [@"the Quick brown fox jumps over The lazy dog" componentsSeparatedByString:@" "];
    NSEnumerator *e = [list objectEnumerator];
    NSString *w;
    while ((w = [e nextObject])) {
        int n = [[words objectForKey:w] intValue];
        [words setObject:[NSNumber numberWithInt:n + 1] forKey:w];
    }
    AVLTree *copy = [words copy];
    [words setObject:@"changed" forKey:@"fox"];
    printf("%s\n%s\n", [[words description] UTF8String], [[copy description] UTF8String]);
    printf("%s\n", [[[words keyEnumerator] allObjects] count] == [words count] ? "ok" : "bad");
    [words release];
    printf("%d\n", [[copy objectForKey:@"THE"] intValue]);
    [copy release];
    [pool drain];
    return 0;
}
