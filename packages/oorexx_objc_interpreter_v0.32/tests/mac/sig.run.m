#import <stdio.h>
#import <objc/runtime.h>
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

static void tell(Class c, const char *n) { unsigned k; unsigned i; Method *m;
 m = class_copyMethodList(c, &k); for (i = 0; i < k; i++) printf("%s - %s %s\n", n, sel_getName(method_getName(m[i])), method_getTypeEncoding(m[i]));
 m = class_copyMethodList(object_getClass(c), &k); for (i = 0; i < k; i++) printf("%s + %s %s\n", n, sel_getName(method_getName(m[i])), method_getTypeEncoding(m[i]));
 objc_property_t *p = class_copyPropertyList(c, &k); for (i = 0; i < k; i++) printf("%s P %s %s\n", n, property_getName(p[i]), property_getAttributes(p[i]));
 Ivar *v = class_copyIvarList(c, &k); for (i = 0; i < k; i++) printf("%s V %s %s %ld\n", n, ivar_getName(v[i]), ivar_getTypeEncoding(v[i]), (long)ivar_getOffset(v[i])); }
int main(void) {
tell([T class], "T");
printf("E e1 %s\n", e1);
printf("E e2 %s\n", e2);
printf("E e3 %s\n", e3);
printf("E e4 %s\n", e4);
printf("E e5 %s\n", e5);
printf("E e6 %s\n", e6);
printf("E e7 %s\n", e7);
printf("E e8 %s\n", e8);
printf("E e9 %s\n", e9);
printf("E e10 %s\n", e10);
printf("E e11 %s\n", e11);
printf("E e12 %s\n", e12);
printf("E e13 %s\n", e13);
printf("E e14 %s\n", e14);
printf("E e15 %s\n", e15);
printf("E e16 %s\n", e16);
printf("E e17 %s\n", e17);
printf("E e18 %s\n", e18);
printf("E e19 %s\n", e19);
printf("E e20 %s\n", e20);
printf("E e21 %s\n", e21);
printf("E e22 %s\n", e22);
printf("E e23 %s\n", e23);
printf("E e24 %s\n", e24);
printf("E e25 %s\n", e25);
printf("E e26 %s\n", e26);
printf("E e27 %s\n", e27);
printf("E e28 %s\n", e28);
printf("E e29 %s\n", e29);
printf("E e30 %s\n", e30);
printf("E e31 %s\n", e31);
return 0; }
