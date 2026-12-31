// -fno-objc-arc  a tiny Lisp: tagged objects, NSObject subclasses as cells, environment chain, tail calls by exception-free trampoline, blocks and function pointers as primitives
#import <Foundation/Foundation.h>
#include <ctype.h>
#include <string.h>
#include <stdlib.h>
#include <setjmp.h>
@class Env; typedef id (*Prim)(NSArray *a);
@interface Symbol : NSObject <NSCopying> { NSString *name; } + (Symbol *)named:(NSString *)n; - (NSString *)name; @end
@interface Pair : NSObject { @public id car, cdr; } + (Pair *)car:(id)a cdr:(id)d; @end
@interface Primitive : NSObject { @public Prim fn; const char *name; } @end
@interface Closure : NSObject { @public id params, body; Env *env; } @end
@interface Env : NSObject { NSMutableDictionary *vars; Env *up; } - (id)initWithParent:(Env *)e; - (id)get:(Symbol *)s; - (void)set:(id)v for:(Symbol *)s; - (Env *)holding:(Symbol *)s; @end
static jmp_buf oops; static char message[128]; static Symbol *sQuote, *sIf, *sDefine, *sLambda, *sBegin, *sSet, *sLet, *sDefmacro;
static id fail(const char *f, ...) { va_list l; va_start(l, f); vsnprintf(message, sizeof message, f, l); va_end(l); longjmp(oops, 1); return nil; }
@implementation Symbol
static NSMutableDictionary *table;
+ (Symbol *)named:(NSString *)n { Symbol *s = [table objectForKey:n]; if (s) return s; if (!table) table = [[NSMutableDictionary alloc] init]; s = [[Symbol alloc] init]; s->name = [n copy]; [table setObject:s forKey:n]; [s release]; return s; }
- (void)dealloc { [name release]; [super dealloc]; } - (NSString *)name { return name; } - (id)copyWithZone:(NSZone *)z { return [self retain]; } - (NSString *)description { return name; }
@end
static NSNull *null(void) { return [NSNull null]; }
@implementation Pair
+ (Pair *)car:(id)a cdr:(id)d { Pair *p = [[[self alloc] init] autorelease]; p->car = [a retain]; p->cdr = [d retain]; return p; } - (void)dealloc { [car release]; [cdr release]; [super dealloc]; }
- (NSString *)description { NSMutableString *s = [NSMutableString stringWithString:@"("]; id p = self; for (;;) { id a = ((Pair *)p)->car; [s appendString:a == null() ? @"()" : [a description]]; p = ((Pair *)p)->cdr; if (![p isKindOfClass:[Pair class]]) break; [s appendString:@" "]; } if (p != null()) [s appendFormat:@" . %@", p]; [s appendString:@")"]; return s; }
@end
@implementation Primitive - (NSString *)description { return [NSString stringWithFormat:@"#<%s>", name]; } @end
@implementation Closure - (void)dealloc { [params release]; [body release]; [env release]; [super dealloc]; } - (NSString *)description { return @"#<closure>"; } @end
@implementation Env
- (id)initWithParent:(Env *)e { if ((self = [super init])) { up = [e retain]; vars = [[NSMutableDictionary alloc] init]; } return self; } - (void)dealloc { [vars release]; [up release]; [super dealloc]; }
- (Env *)holding:(Symbol *)s { Env *e; for (e = self; e; e = e->up) if ([e->vars objectForKey:s]) return e; return nil; } - (id)get:(Symbol *)s { Env *e = [self holding:s]; return e ? [e->vars objectForKey:s] : fail("unbound %s", [[s name] UTF8String]); } - (void)set:(id)v for:(Symbol *)s { [vars setObject:v forKey:s]; }
@end
static id read1(const char **p);
static id readList(const char **p) { while (isspace(**p)) ++*p; if (**p == ')') { ++*p; return null(); } if (!**p) return fail("end in list"); if (**p == '.' && isspace((*p)[1])) { ++*p; id t = read1(p); while (isspace(**p)) ++*p; if (*(*p)++ != ')') return fail("bad dot"); return t; } id a = read1(p); return [Pair car:a cdr:readList(p)]; }
static id read1(const char **p) { while (isspace(**p)) ++*p; switch (**p) { case 0: return nil; case '(': ++*p; return readList(p); case ')': return fail("stray )"); case '\'': ++*p; return [Pair car:sQuote cdr:[Pair car:read1(p) cdr:null()]]; case '"': { const char *b = ++*p; while (**p && **p != '"') ++*p; NSString *s = [[[NSString alloc] initWithBytes:b length:*p - b encoding:NSUTF8StringEncoding] autorelease]; ++*p; return s; } default: { const char *b = *p; char *end; long n = strtol(b, &end, 10); while (**p && !isspace(**p) && !strchr("()'", **p)) ++*p; if (end == *p) return [NSNumber numberWithLong:n]; return [Symbol named:[[[NSString alloc] initWithBytes:b length:*p - b encoding:NSASCIIStringEncoding] autorelease]]; } } }
#define CAR(x) (((Pair *)(x))->car)
#define CDR(x) (((Pair *)(x))->cdr)
#define CADR(x) CAR(CDR(x))
static BOOL truth(id v) { return !(v == null() || ([v isKindOfClass:[NSNumber class]] && !strcmp([v objCType], [[NSNumber numberWithBool:YES] objCType]) && ![v boolValue])); }
static id eval(id x, Env *e);
static id progn(id b, Env *e) { id v = null(); for (; b != null(); b = CDR(b)) v = eval(CAR(b), e); return v; }
static Env *bindArgs(Closure *c, NSArray *a) { Env *e = [[[Env alloc] initWithParent:c->env] autorelease]; id p = c->params; NSUInteger i = 0; for (; [p isKindOfClass:[Pair class]]; p = CDR(p)) { if (i >= [a count]) fail("too few arguments"); [e set:[a objectAtIndex:i++] for:CAR(p)]; } if (p != null()) { id l = null(); NSUInteger n = [a count]; while (n > i) l = [Pair car:[a objectAtIndex:--n] cdr:l]; [e set:l for:p]; } else if (i < [a count]) fail("too many arguments"); return e; }
static id apply(id f, NSArray *a) { if ([f isMemberOfClass:[Primitive class]]) return ((Primitive *)f)->fn(a); if (![f isMemberOfClass:[Closure class]]) return fail("%s is no function", [[f description] UTF8String]); return progn(((Closure *)f)->body, bindArgs(f, a)); }
static Closure *closure(id params, id body, Env *e) { Closure *c = [[[Closure alloc] init] autorelease]; c->params = [params retain]; c->body = [body retain]; c->env = [e retain]; return c; }
static id eval(id x, Env *e) { for (;;) { if ([x isKindOfClass:[Symbol class]]) return [e get:x]; if (![x isKindOfClass:[Pair class]]) return x; id op = CAR(x), r = CDR(x);
  if (op == sQuote) return CAR(r); if (op == sIf) { x = truth(eval(CAR(r), e)) ? CADR(r) : CDR(CDR(r)) == null() ? null() : CAR(CDR(CDR(r))); continue; }
  if (op == sDefine) { if ([CAR(r) isKindOfClass:[Pair class]]) { [e set:closure(CDR(CAR(r)), CDR(r), e) for:CAR(CAR(r))]; return CAR(CAR(r)); } [e set:eval(CADR(r), e) for:CAR(r)]; return CAR(r); }
  if (op == sSet) { Env *h = [e holding:CAR(r)]; if (!h) return fail("unbound %s", [[CAR(r) name] UTF8String]); id v = eval(CADR(r), e); [h set:v for:CAR(r)]; return v; } if (op == sLambda) return closure(CAR(r), CDR(r), e);
  if (op == sBegin) { while (CDR(r) != null()) { eval(CAR(r), e); r = CDR(r); } x = CAR(r); continue; }
  if (op == sLet) { Env *n = [[[Env alloc] initWithParent:e] autorelease]; id b; for (b = CAR(r); b != null(); b = CDR(b)) [n set:eval(CADR(CAR(b)), e) for:CAR(CAR(b))]; return progn(CDR(r), n); }
  id f = eval(op, e); NSMutableArray *a = [NSMutableArray array]; for (; r != null(); r = CDR(r)) [a addObject:eval(CAR(r), e)]; if ([f isMemberOfClass:[Closure class]]) { Closure *c = f; e = bindArgs(c, a); id b = c->body; while (CDR(b) != null()) { eval(CAR(b), e); b = CDR(b); } x = CAR(b); continue; } return apply(f, a); } }
#define NUM(i) [[a objectAtIndex:i] longValue]
#define FOLD(n, op) static id n(NSArray *a) { long r = NUM(0); NSUInteger i; for (i = 1; i < [a count]; i++) r = r op NUM(i); return [NSNumber numberWithLong:r]; }
FOLD(add, +) FOLD(sub, -) FOLD(mul, *)
static id lt(NSArray *a) { return [NSNumber numberWithBool:NUM(0) < NUM(1)]; } static id eq(NSArray *a) { return [NSNumber numberWithBool:[[a objectAtIndex:0] isEqual:[a objectAtIndex:1]]]; } static id cons(NSArray *a) { return [Pair car:[a objectAtIndex:0] cdr:[a objectAtIndex:1]]; } static id car(NSArray *a) { id x = [a objectAtIndex:0]; return [x isKindOfClass:[Pair class]] ? CAR(x) : fail("car of %s", [[x description] UTF8String]); } static id cdr(NSArray *a) { return CDR([a objectAtIndex:0]); } static id nullp(NSArray *a) { return [NSNumber numberWithBool:[a objectAtIndex:0] == null()]; } static id applyP(NSArray *a) { NSMutableArray *l = [NSMutableArray array]; id p; for (p = [a objectAtIndex:1]; p != null(); p = CDR(p)) [l addObject:CAR(p)]; return apply([a objectAtIndex:0], l); }
static const struct { const char *n; Prim f; } prims[] = { { "+", add }, { "-", sub }, { "*", mul }, { "<", lt }, { "=", eq }, { "cons", cons }, { "car", car }, { "cdr", cdr }, { "null?", nullp }, { "apply", applyP } };
int main(void) { NSAutoreleasePool *pool = [NSAutoreleasePool new]; sQuote = [Symbol named:@"quote"]; sIf = [Symbol named:@"if"]; sDefine = [Symbol named:@"define"]; sLambda = [Symbol named:@"lambda"]; sBegin = [Symbol named:@"begin"]; sSet = [Symbol named:@"set!"]; sLet = [Symbol named:@"let"]; Env *g = [[Env alloc] initWithParent:nil]; size_t i; for (i = 0; i < sizeof prims / sizeof *prims; i++) { Primitive *p = [Primitive new]; p->fn = prims[i].f; p->name = prims[i].n; [g set:p for:[Symbol named:[NSString stringWithUTF8String:p->name]]]; [p release]; }
 const char *src[] = { "(define (fact n) (if (< n 2) 1 (* n (fact (- n 1)))))(fact 4)", "(define (map f l) (if (null? l) '() (cons (f (car l)) (map f (cdr l))))) (map (lambda (x) (* x x)) '(1 2 3))", "(define (counter) (let ((n 0)) (lambda () (set! n (+ n 1)) n))) (define c (counter)) (c) (c) (cons (c) ((counter)))", "(define (loop n acc) (if (= n 0) acc (loop (- n 1) (+ acc n)))) (loop 3 0)", "'(a (b . c) () \"s\" . d)", "(apply + '(1 2 3))", "((lambda (a . r) r) 1 2 3)", "(car 5)", "nope", "(1 2)", "(fact", ")", "((lambda (x) x))", "car", "(let ((x 2) (y 3)) (begin (define z 9) (* x y z)))" }; volatile size_t k;
 for (k = 0; k < sizeof src / sizeof *src; k++) { NSAutoreleasePool *in = [NSAutoreleasePool new]; const char *p = src[k]; id x, v = nil; if (setjmp(oops) == 0) { while ((x = read1(&p))) v = eval(x, g); printf("%s\n", [[v description] UTF8String]); } else printf("error: %s\n", message); [in release]; } [g release]; [pool release]; return 0; }
