// -fno-objc-arc   an RPN calculator with a state table of selectors, NSScanner, NSNumber boxes, categories on system classes, varargs, C callbacks
#import <Foundation/Foundation.h>
#import <objc/objc-runtime.h>
#include <math.h>
typedef double (*Unary)(double);
@interface NSMutableArray (Stack) - (void)push:(id)o; - (id)pop; - (id)peek; @end
@implementation NSMutableArray (Stack)
- (void)push:(id)o { [self addObject:o]; }
- (id)pop { id o = [[[self lastObject] retain] autorelease]; if (!o) [NSException raise:@"StackUnderflow" format:@"nothing to pop"]; [self removeLastObject]; return o; }
- (id)peek { return [self lastObject]; }
@end
@interface Operation : NSObject { NSString *name; int arity; } - (id)initWithName:(NSString *)n arity:(int)a; - (double)apply:(double *)args; - (NSString *)name; - (int)arity; @end
@interface FuncOperation : Operation { Unary fn; } - (id)initWithName:(NSString *)n function:(Unary)f; @end
@interface SelectorOperation : Operation { SEL sel; id target; } - (id)initWithName:(NSString *)n target:(id)t selector:(SEL)s; @end
@implementation Operation
- (id)initWithName:(NSString *)n arity:(int)a { if (self = [super init]) { name = [n copy]; arity = a; } return self; }
- (void)dealloc { [name release]; [super dealloc]; }
- (double)apply:(double *)args { [NSException raise:NSGenericException format:@"%@ must override %s", [self class], sel_getName(_cmd)]; return 0; }
- (NSString *)name { return name; } - (int)arity { return arity; }
@end
@implementation FuncOperation
- (id)initWithName:(NSString *)n function:(Unary)f { if (self = [super initWithName:n arity:1]) fn = f; return self; }
- (double)apply:(double *)args { return fn(args[0]); }
@end
@implementation SelectorOperation
- (id)initWithName:(NSString *)n target:(id)t selector:(SEL)s { NSMethodSignature *m = [t methodSignatureForSelector:s]; if (!m) { [self release]; return nil; } if (self = [super initWithName:n arity:(int)[m numberOfArguments] - 2]) { sel = s; target = t; } return self; }
- (double)apply:(double *)a { NSInvocation *i = [NSInvocation invocationWithMethodSignature:[target methodSignatureForSelector:sel]]; double r; int k; [i setSelector:sel]; for (k = 0; k < arity; k++) [i setArgument:&a[k] atIndex:k + 2]; [i invokeWithTarget:target]; [i getReturnValue:&r]; return r; }
@end
@interface Calculator : NSObject { NSMutableArray *stack; NSMutableDictionary *ops, *vars; NSUInteger done; } - (double)evaluate:(NSString *)s; - (void)define:(Operation *)o; - (void)defineAll:(Operation *)o, ...; @end
@implementation Calculator
- (id)init { if (!(self = [super init])) return nil; stack = [[NSMutableArray alloc] init]; ops = [[NSMutableDictionary alloc] init]; vars = [[NSMutableDictionary alloc] init];
    unsigned n = 0, i; Method *m = class_copyMethodList([self class], &n); for (i = 0; i < n; i++) { NSString *s = NSStringFromSelector(method_getName(m[i])); if ([s hasPrefix:@"op_"]) { NSString *nm = [[[s substringFromIndex:3] componentsSeparatedByString:@":"] objectAtIndex:0]; SelectorOperation *o = [[SelectorOperation alloc] initWithName:nm target:self selector:method_getName(m[i])]; [self define:o]; [o release]; } } free(m); return self; }
- (void)dealloc { [stack release]; [ops release]; [vars release]; [super dealloc]; }
- (void)define:(Operation *)o { [ops setObject:o forKey:[o name]]; }
- (void)defineAll:(Operation *)o, ... { va_list l; va_start(l, o); while (o) { [self define:o]; [o release]; o = va_arg(l, id); } va_end(l); }
- (double)op_add:(double)a to:(double)b { return a + b; } - (double)op_sub:(double)a from:(double)b { return a - b; } - (double)op_mul:(double)a by:(double)b { return a * b; } - (double)op_div:(double)a by:(double)b { if (b == 0) [NSException raise:@"DivideByZero" format:@"%g / 0", a]; return a / b; } - (double)op_clamp:(double)v min:(double)lo max:(double)hi { return v < lo ? lo : v > hi ? hi : v; }
- (double)evaluate:(NSString *)src {
    NSAutoreleasePool *p = [NSAutoreleasePool new]; NSScanner *s = [NSScanner scannerWithString:src]; double v, r; NSString *w; id problem = nil; [stack removeAllObjects];
    NS_DURING
      while (![s isAtEnd]) {
        if ([s scanDouble:&v]) { [stack push:[NSNumber numberWithDouble:v]]; continue; }
        if ([s scanString:@"=" intoString:nil]) { if (![s scanCharactersFromSet:[NSCharacterSet letterCharacterSet] intoString:&w]) [NSException raise:@"Syntax" format:@"name expected at %lu", (unsigned long)[s scanLocation]]; [vars setObject:[stack peek] forKey:w]; continue; }
        if (![s scanCharactersFromSet:[NSCharacterSet letterCharacterSet] intoString:&w]) [NSException raise:@"Syntax" format:@"'%@'", [src substringFromIndex:[s scanLocation]]];
        Operation *o = [ops objectForKey:w]; if (o) { double a[4]; int i; for (i = [o arity] - 1; i >= 0; i--) a[i] = [[stack pop] doubleValue]; [stack push:[NSNumber numberWithDouble:[o apply:a]]]; done++; }
        else if ([vars objectForKey:w]) [stack push:[vars objectForKey:w]]; else [NSException raise:@"Unknown" format:@"%@", w];
      }
    NS_HANDLER problem = [localException retain]; NS_ENDHANDLER
    r = [stack count] ? [[stack peek] doubleValue] : NAN; [p release]; if (problem) [[problem autorelease] raise]; return r; }
- (NSString *)description { return [NSString stringWithFormat:@"%lu ops, %lu done, %@", (unsigned long)[ops count], (unsigned long)done, [[[ops allKeys] sortedArrayUsingSelector:@selector(compare:)] componentsJoinedByString:@" "]]; }
@end
int main(void) {
    NSAutoreleasePool *pool = [NSAutoreleasePool new]; Calculator *c = [[Calculator alloc] init];
    [c defineAll:[[FuncOperation alloc] initWithName:@"sqrt" function:sqrt], [[FuncOperation alloc] initWithName:@"sin" function:sin], [[Operation alloc] initWithName:@"bad" arity:0], nil];
    const char *t[] = { "1 2 add 3 mul", "2 sqrt", "10 4 sub =x x x mul", "x 0 div", "add", "5 1 3 clamp", "1 $", "3 =", "foo", "bad", "0 sin 1e3 add", "" }; int i;
    for (i = 0; i < (int)(sizeof t / sizeof t[0]); i++) { NS_DURING printf("%s -> %.6g\n", t[i], [c evaluate:[NSString stringWithUTF8String:t[i]]]); NS_HANDLER printf("%s -> %s: %s\n", t[i], [[localException name] UTF8String], [[localException reason] UTF8String]); NS_ENDHANDLER }
    printf("%s\n", [[c description] UTF8String]); [c release]; [pool drain]; return 0; }
