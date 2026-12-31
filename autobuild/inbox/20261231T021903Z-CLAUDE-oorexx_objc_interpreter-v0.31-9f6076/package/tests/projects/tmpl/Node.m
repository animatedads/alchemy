#import "Node.h"
#import "Context.h"
static NSMutableDictionary *registry;
@implementation Node
@synthesize line;
+ (void)registerTag:(NSString *)t { if (!registry) registry = [NSMutableDictionary new]; [registry setObject:self forKey:t]; }
+ (Class)classForTag:(NSString *)t { return [registry objectForKey:t]; }
+ (instancetype)nodeWithArguments:(NSArray *)a line:(NSUInteger)n { Node *x = [[self new] autorelease]; x.line = n; if ([x respondsToSelector:@selector(setArguments:)]) [(BlockNode *)x setArguments:a]; return x; }
- (void)renderInto:(NSMutableString *)out context:(Context *)c { NSAssert1(NO, @"%@ is abstract", [self class]); }
- (BOOL)takesBody { return NO; }
@end
@implementation TextNode
- (id)initWithText:(NSString *)t { if (self = [super init]) text = [t copy]; return self; }
- (void)dealloc { [text release]; [super dealloc]; }
- (void)renderInto:(NSMutableString *)out context:(Context *)c { [out appendString:text]; }
@end
@implementation ExprNode
- (void)setArguments:(NSArray *)a { path = [[a objectAtIndex:0] copy]; filters = [[a subarrayWithRange:NSMakeRange(1, [a count] - 1)] retain]; }
- (void)dealloc { [path release]; [filters release]; [super dealloc]; }
- (void)renderInto:(NSMutableString *)out context:(Context *)c { id v = [c valueAt:path]; for (NSString *f in filters) { SEL s = NSSelectorFromString([NSString stringWithFormat:@"filter_%@:", f]); if (![c respondsToSelector:s]) [NSException raise:@"TemplateError" format:@"line %lu: no filter '%@'", (unsigned long)line, f]; v = [c performSelector:s withObject:v]; } if (v) [out appendString:[v description]]; }
@end
@implementation BlockNode
@synthesize arguments;
- (id)init { if (self = [super init]) kids = [NSMutableArray new]; return self; }
- (void)dealloc { [kids release]; [arguments release]; [super dealloc]; }
- (BOOL)takesBody { return YES; }
- (void)addKid:(Node *)n { [kids addObject:n]; }
- (void)renderInto:(NSMutableString *)out context:(Context *)c { for (id <Renderable> k in kids) [k renderInto:out context:c]; }
@end
@implementation NSObject (TemplateValue) - (BOOL)templateTruth { return YES; } @end
@implementation NSNumber (TemplateValue) - (BOOL)templateTruth { return [self boolValue]; } @end
@implementation NSArray (TemplateValue) - (BOOL)templateTruth { return [self count] != 0; } @end
@implementation NSString (TemplateValue) - (BOOL)templateTruth { return [self length] > 0; } @end
@implementation NSNull (TemplateValue) - (BOOL)templateTruth { return NO; } @end
