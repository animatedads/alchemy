#import "Node.h"
#import "Context.h"
@interface IfNode : BlockNode { NSMutableArray *others; BOOL inElse; } - (void)otherwise; @end
@interface ForNode : BlockNode @end
@implementation IfNode
+ (void)load { NSAutoreleasePool *p = [NSAutoreleasePool new]; [self registerTag:@"if"]; [p release]; }
- (void)otherwise { inElse = YES; if (!others) others = [[NSMutableArray alloc] init]; } - (void)dealloc { [others release]; [super dealloc]; }
- (void)addKid:(Node *)n { if (inElse) [others addObject:n]; else [super addKid:n]; }
- (void)renderInto:(NSMutableString *)out context:(Context *)c { BOOL neg = [[arguments objectAtIndex:0] isEqualToString:@"not"]; BOOL yes = [[c valueAt:[arguments lastObject]] templateTruth]; if (yes != neg) [super renderInto:out context:c]; else for (Node *n in others) [n renderInto:out context:c]; }
@end
@implementation ForNode
+ (void)load { NSAutoreleasePool *p = [NSAutoreleasePool new]; [self registerTag:@"for"]; [p release]; }
- (void)setArguments:(NSArray *)a { if ([a count] != 3 || ![[a objectAtIndex:1] isEqual:@"in"]) @throw [NSException exceptionWithName:@"TemplateError" reason:[NSString stringWithFormat:@"line %lu: for X in Y", (unsigned long)self.line] userInfo:nil]; [super setArguments:a]; }
- (void)renderInto:(NSMutableString *)out context:(Context *)c { id all = [c valueAt:[arguments objectAtIndex:2]]; NSUInteger i = 0, n = [all count]; for (id x in all) { NSAutoreleasePool *p = [NSAutoreleasePool new]; NSDictionary *loop = [NSDictionary dictionaryWithObjectsAndKeys:[NSNumber numberWithUnsignedInteger:++i], @"index", [NSNumber numberWithBool:i == n], @"last", nil]; [c push:[NSDictionary dictionaryWithObjectsAndKeys:x, [arguments objectAtIndex:0], loop, @"loop", nil]]; [super renderInto:out context:c]; [c pop]; [p drain]; } }
@end
