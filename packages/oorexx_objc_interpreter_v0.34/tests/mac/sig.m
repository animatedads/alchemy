typedef signed char SC; typedef unsigned int U; typedef struct { double x, y; } Pt; typedef struct { Pt o, s; } Rc; typedef struct Node { int v; struct Node *next; const char *name; char tag[3]; } Node; typedef union { int i; float f; } Un; enum E { a1, b1 }; enum N { m1 = -1, n1 }; typedef enum : unsigned char { q1 } Q; typedef int (*Fn)(int); typedef void (^Bl)(int);
struct Bits { unsigned a:3; int b:5; char c; }; struct Deep { struct Node *p; struct Bits b; const int *q; int *const r; void **vv; };
@protocol P1 @end

#import <Foundation/Foundation.h>
@interface T : NSObject { int iv; const char *cs; NSString *str; id any; __weak id wk; id<P1> pr; Bl bl; Fn fn; unsigned bf:3; int arr[4]; Pt pt; Node *nd; _Bool ok; }
@property int p1; @property (copy) NSString *p2; @property (nonatomic, weak) id p3; @property (readonly) Rc p4; @property (getter=isOn, setter=turn:) _Bool p5; @property (nonatomic, strong) id<P1> p6; @property (assign) char *p7; @property (copy) Bl p8; @property Fn p9; @property (nonatomic, unsafe_unretained) id pa; @property (nonatomic, readonly, strong) NSString *pb; @property (class) int pc; @property Node *pd; @property enum E pe; @property const char *pf; @property (readonly, copy) NSString *pg; @property Class ph; @property SEL pi1; @property long long pj; @property (nonatomic) int pk; @property NSString<P1> *pl;
@end
@implementation T
@dynamic pk, pc; @synthesize p1 = iv;
- (int)a:(int)x { return x; }
- (const char *)b:(signed char [])x c:(unsigned char *)y d:(enum E[4])z { return 0; }
- (int)e:(int [])x f:(int [0])y g:(int [2])z { return 0; }
- (Rc)h:(Rc)r i:(char)c j:(double)d { return r; }
- (void)k:(Node)n l:(Node *)m m:(Un)u { }
- (id)n:(id)o o:(Class)c p:(SEL)s q:(Bl)b r:(Fn)f { return o; }
- (unsigned char)s:(short)a t:(unsigned short)b u:(long)c v:(unsigned long)d w:(float)e x:(_Bool)f { return 0; }
- (void **)y:(const void *)p z:(char **)q aa:(id *)r ab:(NSString **)s ac:(const char **)t ad:(char *const *)u { return 0; }
- (Q)ae:(enum N)a af:(Q)q ag:(struct Deep)d ah:(struct Deep *)e { return q; }
- (oneway void)ai:(in int)x aj:(out int *)y ak:(inout id *)z al:(bycopy id)w { }
- (const int *)am:(int (*)[3])x an:(int (*(*)(int))(void))y ao:(__int128)z { return 0; }
- (instancetype)ap:(const id)x aq:(const Pt)y ar:(const Pt *)z as:(volatile int *)v at:(Node **)n { return self; }
- (void)au:(int)x, ... { }
+ (long double)av:(const char *const)x aw:(const char [])y ax:(Fn *)z ay:(const Fn)v { return 0; }
@end
const char *e1=@encode(Node), *e2=@encode(Node *), *e3=@encode(Node **), *e4=@encode(struct Bits), *e5=@encode(struct Deep), *e6=@encode(struct Deep *), *e7=@encode(const char *), *e8=@encode(char *const), *e9=@encode(int[3][4]), *e10=@encode(Un), *e11=@encode(enum N), *e12=@encode(Q), *e13=@encode(Bl), *e14=@encode(Fn), *e15=@encode(T), *e16=@encode(T *), *e17=@encode(T *__strong *), *e18=@encode(const void *), *e19=@encode(void), *e20=@encode(Pt[2]), *e21=@encode(char **), *e22=@encode(NSString *), *e23=@encode(id<P1>), *e24=@encode(const int), *e25=@encode(struct Never *), *e26=@encode(long double), *e27=@encode(int(*)[2]), *e28=@encode(_Bool), *e29=@encode(SEL *), *e30=@encode(const Pt *), *e31=@encode(Rc);
