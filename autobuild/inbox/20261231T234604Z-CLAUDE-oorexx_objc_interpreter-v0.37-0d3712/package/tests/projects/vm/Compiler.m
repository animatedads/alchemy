#import "Compiler.h"
NSString *const CompilerException = @"CompilerException";
static int count;
@interface Compiler () - (void)statement; - (void)expression; @end
@implementation Program
- (id)init { if ((self = [super init])) { _room = 8; _code = malloc(_room * sizeof *_code); } count++; return self; } - (void)dealloc { free(_code); printf("program of %zu gone, %d made\n", _count, count); [super dealloc]; }
- (void)word:(word)w { if (_count == _room) _code = realloc(_code, (_room *= 2) * sizeof *_code); _code[_count++] = w; }
- (void)emit:(enum op)op, ... { va_list l; va_start(l, op); [self word:op]; for (int i = 0; i < op_args[op]; i++) [self word:va_arg(l, int)]; va_end(l); }
- (size_t)here { return _count; } - (void)patch:(size_t)a with:(word)v { NSParameterAssert(a < _count); _code[a] = v; } - (const word *)code { return _code; } - (size_t)count { return _count; }
@end
@implementation Compiler
- (id)initWithSource:(NSString *)s { if ((self = [super init])) { _in = [[NSScanner alloc] initWithString:s]; _out = [[Program alloc] init]; _scopes = [[NSMutableArray alloc] initWithObjects:[NSMutableDictionary dictionary], nil]; _functions = [[NSMutableDictionary alloc] init]; } return self; }
- (void)dealloc { [_in release]; [_out release]; [_scopes release]; [_functions release]; [super dealloc]; }
- (void)fail:(NSString *)f, ... { va_list l; va_start(l, f); NSString *m = [[[NSString alloc] initWithFormat:f arguments:l] autorelease]; va_end(l); @throw [NSException exceptionWithName:CompilerException reason:[NSString stringWithFormat:@"%@ at %lu", m, (unsigned long)[_in scanLocation]] userInfo:nil]; }
- (BOOL)take:(NSString *)t { return [_in scanString:t intoString:NULL]; } - (void)want:(NSString *)t { if (![self take:t]) [self fail:@"'%@' expected", t]; }
- (NSString *)name { NSString *n = nil; NSUInteger at = [_in scanLocation]; if ([_in scanCharactersFromSet:[NSCharacterSet lowercaseLetterCharacterSet] intoString:&n]) return n; [_in setScanLocation:at]; return nil; }
- (int)slot:(NSString *)n make:(BOOL)m { NSMutableDictionary *s = [_scopes lastObject]; NSNumber *k = [s objectForKey:n]; if (!k) { if (!m) [self fail:@"unknown %@", n]; k = [NSNumber numberWithUnsignedInteger:[s count]]; [s setObject:k forKey:n]; } return [k intValue]; }
- (void)primary { int v; NSString *n; if ([_in scanInt:&v]) [_out emit:OP_PUSH, v]; else if ([self take:@"("]) { [self expression]; [self want:@")"]; } else if ((n = [self name])) { if ([self take:@"("]) { NSArray *f = [_functions objectForKey:n]; if (!f) [self fail:@"no function %@", n]; int k = 0; while (![self take:@")"]) { if (k) [self want:@","]; [self expression]; k++; } if (k != [[f objectAtIndex:1] intValue]) [self fail:@"%@ wants %@", n, [f objectAtIndex:1]]; [_out emit:OP_CALL, [[f objectAtIndex:0] intValue], k]; } else [_out emit:OP_LOAD, [self slot:n make:NO]]; } else [self fail:@"value expected"]; }
- (void)product { [self primary]; for (;;) { enum op o; if ([self take:@"*"]) o = OP_MUL; else if ([self take:@"/"]) o = OP_DIV; else return; [self primary]; [_out emit:o]; } }
- (void)sum { [self product]; for (;;) { enum op o; if ([self take:@"+"]) o = OP_ADD; else if ([self take:@"-"]) o = OP_SUB; else return; [self product]; [_out emit:o]; } }
- (void)expression { [self sum]; if ([self take:@"<"]) { [self sum]; [_out emit:OP_LESS]; } else if ([self take:@"=="]) { [self sum]; [_out emit:OP_EQUAL]; } }
- (void)block { [self want:@"{"]; while (![self take:@"}"]) { if ([_in isAtEnd]) [self fail:@"unclosed"]; [self statement]; } }
- (void)statement { NSString *n = [self name]; if (!n) [self fail:@"statement expected"];
  if ([n isEqual:@"print"]) { [self expression]; [_out emit:OP_PRINT]; [self want:@";"]; }
  else if ([n isEqual:@"let"]) { NSString *v = [self name]; [self want:@"="]; [self expression]; int had = [[_scopes lastObject] count], s = [self slot:v make:YES]; if (s != had || [_scopes count] > 1) [_out emit:OP_STORE, s]; else [_out emit:OP_STORE, s]; [self want:@";"]; }
  else if ([n isEqual:@"while"]) { size_t top = [_out here]; [self expression]; [_out emit:OP_JZ, 0]; size_t hole = [_out here] - 1; [self block]; [_out emit:OP_JUMP, (int)top]; [_out patch:hole with:(word)[_out here]]; }
  else if ([n isEqual:@"if"]) { [self expression]; [_out emit:OP_JZ, 0]; size_t hole = [_out here] - 1; [self block]; if ([self take:@"else"]) { [_out emit:OP_JUMP, 0]; [_out patch:hole with:(word)[_out here]]; hole = [_out here] - 1; [self block]; } [_out patch:hole with:(word)[_out here]]; }
  else if ([n isEqual:@"return"]) { [self expression]; [_out emit:OP_RET]; [self want:@";"]; }
  else if ([n isEqual:@"def"]) { NSString *f = [self name]; [self want:@"("]; [_out emit:OP_JUMP, 0]; size_t hole = [_out here] - 1; NSMutableDictionary *scope = [NSMutableDictionary dictionary]; [_scopes addObject:scope]; NSUInteger k = 0; while (![self take:@")"]) { if (k++) [self want:@","]; [self slot:[self name] make:YES]; } [_functions setObject:[NSArray arrayWithObjects:[NSNumber numberWithUnsignedLong:[_out here]], [NSNumber numberWithUnsignedInteger:[scope count]], nil] forKey:f]; [self block]; [_out emit:OP_PUSH, 0]; [_out emit:OP_RET]; [_scopes removeLastObject]; [_out patch:hole with:(word)[_out here]]; }
  else [self fail:@"unknown word %@", n]; }
+ (Program *)compile:(NSString *)s { Compiler *c = [[[self alloc] initWithSource:s] autorelease]; [c->_out emit:OP_PUSH, 0]; for (int i = 1; i < 4; i++) [c->_out emit:OP_PUSH, 0]; while (![c->_in isAtEnd]) [c statement]; [c->_out emit:OP_HALT]; return [[c->_out retain] autorelease]; }
@end
