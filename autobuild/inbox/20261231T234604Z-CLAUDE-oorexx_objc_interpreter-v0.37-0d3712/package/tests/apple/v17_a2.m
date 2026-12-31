#import <Foundation/Foundation.h>
/* a small language: tokens, a parser by precedence, a tree that runs */
typedef enum { TNum, TName, TOp, TEnd } TokKind;
@interface Tok : NSObject { @public TokKind kind; NSString *text; double value; }
@end
@implementation Tok
@end
@interface Node : NSObject
- (double)run:(NSMutableDictionary<NSString *, NSNumber *> *)env;
@end
@implementation Node
- (double)run:(NSMutableDictionary *)env { [self doesNotRecognizeSelector:_cmd]; return NAN; }
@end
@interface Num : Node { double _v; } @end
@implementation Num
- (id)initWith:(double)v { self = [super init]; if (self) _v = v; return self; }
- (double)run:(NSMutableDictionary *)env { return _v; }
- (NSString *)description { return [NSString stringWithFormat:@"%g", _v]; }
@end
@interface Var : Node @property (copy) NSString *name; @end
@implementation Var
- (double)run:(NSMutableDictionary *)env {
  NSNumber *n = env[self.name];
  if (n == nil) [NSException raise:@"Unknown" format:@"no %@ here", self.name];
  return n.doubleValue;
}
- (NSString *)description { return _name; }
@end
@interface Bin : Node
@property (assign) unichar op; @property (strong) Node *l, *r;
@end
@implementation Bin
- (double)run:(NSMutableDictionary *)env {
  if (self.op == '=') { double v = [self.r run:env]; env[((Var *)self.l).name] = @(v); return v; }
  double a = [_l run:env], b = [_r run:env];
  switch (_op) {
    case '+': return a + b;
    case '-': return a - b;
    case '*': return a * b;
    case '/': if (b == 0) @throw [NSException exceptionWithName:@"Div" reason:@"by zero" userInfo:@{@"left": @(a)}]; return a / b;
    case '^': return pow(a, b);
    default: return 0;
  }
}
- (NSString *)description { return [NSString stringWithFormat:@"(%@ %C %@)", _l, _op, _r]; }
@end
@interface Parser : NSObject { NSArray *_toks; NSUInteger _at; }
- (instancetype)initWithString:(NSString *)s;
- (Node *)parse;
@end
@implementation Parser
- (instancetype)initWithString:(NSString *)s {
  if (!(self = [super init])) return nil;
  NSMutableArray *a = [NSMutableArray new]; NSScanner *sc = [NSScanner scannerWithString:s];
  NSCharacterSet *letters = [NSCharacterSet letterCharacterSet];
  while (!sc.isAtEnd) {
    Tok *t = [Tok new]; NSString *w; double d;
    if ([[NSCharacterSet decimalDigitCharacterSet] characterIsMember:[s characterAtIndex:[self skip:sc in:s]]] && [sc scanDouble:&d]) { t->kind = TNum; t->value = d; }
    else if ([sc scanCharactersFromSet:letters intoString:&w]) { t->kind = TName; t->text = w; }
    else { NSUInteger p = [self skip:sc in:s]; t->kind = TOp; t->text = [s substringWithRange:NSMakeRange(p, 1)]; sc.scanLocation = p + 1; }
    [a addObject:t];
  }
  [a addObject:[Tok new]]; ((Tok *)a.lastObject)->kind = TEnd;
  _toks = [a copy]; return self;
}
- (NSUInteger)skip:(NSScanner *)sc in:(NSString *)s {
  NSUInteger p = sc.scanLocation; while (p < s.length && [NSCharacterSet.whitespaceCharacterSet characterIsMember:[s characterAtIndex:p]]) p++; return p;
}
- (Tok *)next { return _toks[_at++]; }
- (Tok *)peek { return _toks[_at]; }
static int power(Tok *t) {
  static NSDictionary *table; static dispatch_once_t once;
  dispatch_once(&once, ^{ table = @{@"=": @1, @"+": @2, @"-": @2, @"*": @3, @"/": @3, @"^": @4}; });
  return t->kind == TOp ? [table[t->text] intValue] : 0;
}
- (Node *)atom {
  Tok *t = [self next];
  switch (t->kind) {
    case TNum: return [[Num alloc] initWith:t->value];
    case TName: { Var *v = [Var new]; v.name = t->text; return v; }
    case TOp:
      if ([t->text isEqualToString:@"("]) { Node *n = [self level:1]; if (![[self next]->text isEqualToString:@")"]) [NSException raise:NSGenericException format:@"a ) is missing"]; return n; }
      if ([t->text isEqualToString:@"-"]) { Bin *b = [Bin new]; b.op = '-'; b.l = [[Num alloc] initWith:0]; b.r = [self level:4]; return b; }
    default: [NSException raise:NSGenericException format:@"not expected: %@", t->text ?: @"the end"];
  }
  return nil;
}
- (Node *)level:(int)min {
  Node *l = [self atom];
  for (int p; (p = power([self peek])) >= min && p > 0;) {
    Bin *b = [[Bin alloc] init]; b.op = [[self next]->text characterAtIndex:0]; b.l = l;
    b.r = [self level:(b.op == '^' || b.op == '=') ? p : p + 1]; l = b;
  }
  return l;
}
- (Node *)parse { Node *n = [self level:1]; if ([self peek]->kind != TEnd) [NSException raise:NSGenericException format:@"left over: %@", [self peek]->text]; return n; }
@end
int main(void) {
  @autoreleasepool {
    NSMutableDictionary *env = [@{@"pi": @(M_PI)} mutableCopy];
    for (NSString *s in @[@"1 + 2 * 3", @"x = (4 - 1) ^ 2 ^ 2 / 9", @"y = -x + 2.5e1", @"x / (y - y)", @"2 *", @"(1 + 2", @"3 4", @"q + 1", @"pi * 2", @"a = b = 7", @"a - b - 1"]) {
      @try {
        Node *n = [[[Parser alloc] initWithString:s] parse];
        printf("%s -> %s = %.6g\n", s.UTF8String, n.description.UTF8String, [n run:env]);
      } @catch (NSException *e) { printf("%s -> %s: %s %s\n", s.UTF8String, e.name.UTF8String, e.reason.UTF8String, e.userInfo ? [e.userInfo[@"left"] stringValue].UTF8String : "-"); }
      @finally { }
    }
    for (NSString *k in [env.allKeys sortedArrayUsingSelector:@selector(caseInsensitiveCompare:)]) printf("%s=%s ", k.UTF8String, [env[k] stringValue].UTF8String);
    puts("");
  }
  return 0;
}
