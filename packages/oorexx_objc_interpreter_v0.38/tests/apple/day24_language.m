#import <Foundation/Foundation.h>
#include <math.h>
#ifndef __APPLE__
#define nullable
#endif
#include <stdio.h>
#include <string.h>
#include <stdlib.h>
#include <ctype.h>
/* an arithmetic language: lexer in C, tree in Objective-C (class cluster), blocks as builtins */
enum { T_NUM = 256, T_ID, T_LET, T_IF, T_THEN, T_ELSE, T_FN, T_LE, T_EQ, T_NE, T_EOF };
static const char *src; static double numval; static char idbuf[32]; static int tok;
static int lex(void) {
    while (isspace((unsigned char)*src)) src++;
    if (*src == '\0') return T_EOF;
    if (isdigit((unsigned char)*src) || (*src == '.' && isdigit((unsigned char)src[1]))) { char *end; numval = strtod(src, &end); src = end; return T_NUM; }
    if (isalpha((unsigned char)*src) || *src == '_') {
        size_t n = strspn(src, "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ_0123456789");
        if (n >= sizeof idbuf) n = sizeof idbuf - 1;
        memcpy(idbuf, src, n); idbuf[n] = 0; src += n;
        static const struct { const char *w; int t; } kw[] = { { "let", T_LET }, { "if", T_IF }, { "then", T_THEN }, { "else", T_ELSE }, { "fn", T_FN } };
        for (size_t i = 0; i < sizeof kw / sizeof *kw; i++) if (!strcmp(kw[i].w, idbuf)) return kw[i].t;
        return T_ID;
    }
    if (src[0] == '<' && src[1] == '=') { src += 2; return T_LE; }
    if (src[0] == '=' && src[1] == '=') { src += 2; return T_EQ; }
    if (src[0] == '!' && src[1] == '=') { src += 2; return T_NE; }
    return (unsigned char)*src++;
}
#define NEXT() (tok = lex())
#define FAIL(...) @throw [NSException exceptionWithName:@"Syntax" reason:[NSString stringWithFormat:__VA_ARGS__] userInfo:nil]
#define EXPECT(t, what) do { if (tok != (t)) FAIL(@"expected %s before '%.6s'", what, src); NEXT(); } while (0)
typedef double (^Builtin)(NSArray<NSNumber *> *);
@interface Env : NSObject { @public NSMutableDictionary *vars; Env *up; } - (id)lookup:(NSString *)n; + (instancetype)child:(Env *)e; @end
@implementation Env
+ (instancetype)child:(Env *)e { Env *x = [self new]; x->vars = [NSMutableDictionary new]; x->up = e; return x; }
- (id)lookup:(NSString *)n { for (Env *e = self; e; e = e->up) { id v = e->vars[n]; if (v) return v; } @throw [NSException exceptionWithName:@"Name" reason:n userInfo:nil]; }
@end
@interface Node : NSObject - (double)eval:(Env *)e; @end
@interface Num : Node { double v; } @end @interface Var : Node { NSString *n; } @end
@interface Bin : Node { int op; Node *l, *r; } + (Node *)op:(int)o left:(Node *)l right:(Node *)r; @end
@interface Cond : Node { Node *c, *a, *b; } @end @interface Call : Node { NSString *f; NSArray<Node *> *args; } @end
@interface Fun : NSObject { @public NSArray *params; Node *body; Env *env; } @end @implementation Fun @end
static Node *expr(void);
@implementation Node - (double)eval:(Env *)e { [self doesNotRecognizeSelector:_cmd]; return 0; } @end
@implementation Num - (instancetype)initWith:(double)d { if ((self = [super init])) v = d; return self; } - (double)eval:(Env *)e { return v; } @end
@implementation Var - (instancetype)initWith:(NSString *)s { if ((self = [super init])) n = s; return self; } - (double)eval:(Env *)e { return [[e lookup:n] doubleValue]; } @end
@implementation Bin
+ (Node *)op:(int)o left:(Node *)l right:(Node *)r { Bin *b = [Bin new]; b->op = o; b->l = l; b->r = r; return b; }
- (double)eval:(Env *)e {
    double x = [l eval:e], y = [r eval:e];
    switch (op) { case '+': return x + y; case '-': return x - y; case '*': return x * y; case '/': return x / y; case '%': return fmod(x, y); case '^': return pow(x, y); case '<': return x < y; case T_LE: return x <= y; case T_EQ: return x == y; case T_NE: return x != y; }
    return NAN;
}
@end
@implementation Cond - (instancetype)initWith:(Node *)x then:(Node *)y else:(Node *)z { if ((self = [super init])) c = x, a = y, b = z; return self; } - (double)eval:(Env *)e { return [([c eval:e] ? a : b) eval:e]; } @end
@implementation Call
- (instancetype)initWith:(NSString *)n args:(NSArray *)l { if ((self = [super init])) { f = n; args = [l copy]; } return self; }
- (double)eval:(Env *)e {
    NSMutableArray *v = [NSMutableArray arrayWithCapacity:args.count]; for (Node *n in args) [v addObject:@([n eval:e])];
    id fn = [e lookup:f];
    if ([fn isKindOfClass:[Fun class]]) { Fun *u = fn; if (u->params.count != v.count) FAIL(@"%@ takes %lu", f, (unsigned long)u->params.count); Env *in = [Env child:u->env]; [in->vars addEntriesFromDictionary:[NSDictionary dictionaryWithObjects:v forKeys:u->params]]; return [u->body eval:in]; }
    return ((Builtin)fn)(v);
}
@end
static Node *primary(void) {
    Node *n;
    switch (tok) {
        case T_NUM: n = [[Num alloc] initWith:numval]; NEXT(); return n;
        case '-': NEXT(); return [Bin op:'-' left:[[Num alloc] initWith:0] right:primary()];
        case '(': NEXT(); n = expr(); EXPECT(')', "')'"); return n;
        case T_IF: { NEXT(); Node *c = expr(); EXPECT(T_THEN, "then"); Node *a = expr(); EXPECT(T_ELSE, "else"); return [[Cond alloc] initWith:c then:a else:expr()]; }
        case T_ID: { NSString *name = @(idbuf); if (NEXT() != '(') return [[Var alloc] initWith:name]; NSMutableArray *l = [NSMutableArray new]; NEXT(); while (tok != ')') { [l addObject:expr()]; if (tok == ',') NEXT(); else if (tok != ')') FAIL(@"bad call of %@", name); } NEXT(); return [[Call alloc] initWith:name args:l]; }
        default: FAIL(@"unexpected %@", tok == T_EOF ? @"end" : [NSString stringWithFormat:@"'%c'", tok]);
    }
}
static int prec(int t) { switch (t) { case '<': case T_LE: case T_EQ: case T_NE: return 1; case '+': case '-': return 2; case '*': case '/': case '%': return 3; case '^': return 4; default: return -1; } }
static Node *binary(int min) { Node *l = primary(); for (int p; (p = prec(tok)) >= min && p > 0;) { int o = tok; NEXT(); l = [Bin op:o left:l right:binary(o == '^' ? p : p + 1)]; } return l; }
static Node *expr(void) { return binary(1); }
static void run(const char *line, Env *g) {
    src = line; NEXT();
    if (tok == T_LET) { NEXT(); NSString *n = @(idbuf); EXPECT(T_ID, "name"); EXPECT('=', "'='"); g->vars[n] = @([expr() eval:g]); }
    else if (tok == T_FN) { NEXT(); NSString *n = @(idbuf); EXPECT(T_ID, "name"); EXPECT('(', "'('"); NSMutableArray *ps = [NSMutableArray new]; while (tok == T_ID) { [ps addObject:@(idbuf)]; NEXT(); if (tok == ',') NEXT(); } EXPECT(')', "')'"); EXPECT('=', "'='"); Fun *f = [Fun new]; f->params = ps; f->body = expr(); f->env = g; g->vars[n] = f; }
    else printf("%s = %.10g\n", line, [expr() eval:g]);
    if (tok != T_EOF) printf("trailing input\n");
}
int main(void) { @autoreleasepool {
    Env *g = [Env child:nil];
    g->vars[@"pi"] = @(M_PI); g->vars[@"max"] = ^double(NSArray<NSNumber *> *a) { return [[a valueForKeyPath:@"@max.self"] doubleValue]; }; g->vars[@"sqrt"] = ^double(NSArray<NSNumber *> *a) { return sqrt(a[0].doubleValue); };
    const char *lines[] = { "1 + 2 * 3", "2 ^ 3 ^ 2", "-(4 - 6) / .5", "let r = 2.5", "pi * r ^ 2", "max(3, r, 1)", "fn fib(n) = if n < 2 then n else fib(n-1) + fib(n-2)", "fib(8)", "fn hyp(a, b) = sqrt(a*a + b*b)", "hyp(3,4) == 5", "7 % 4 != 3", "1 +", "foo + 1", "hyp(1)", "1 $ 2", "let 3 = 4", "1/0", "10 - 4 - 3", NULL };
    for (const char **l = lines; *l; l++) @try { run(*l, g); } @catch (NSException *e) { printf("%s: %s: %s\n", *l, e.name.UTF8String, e.reason.UTF8String); }
    ((Fun *)g->vars[@"fib"])->env = nil; ((Fun *)g->vars[@"hyp"])->env = nil;
} return 0; }
