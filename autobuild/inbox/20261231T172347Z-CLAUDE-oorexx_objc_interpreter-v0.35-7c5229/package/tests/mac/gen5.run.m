#import <stdio.h>
#import <objc/runtime.h>
#import <Foundation/Foundation.h>
typedef struct S1 { long f0; NSInteger f1[2][2]; const __int128 *f2; double f3; CGPoint f4; struct { int in1; struct Unseen *in2; }; } TS1;
typedef NSComparisonResult Y2;
typedef const double Y3;
typedef struct S4 { unsigned long long f0; const TS1 f1; Y3 f2; unsigned f3[2]; struct S4 *link; } TS4;
typedef union S5 { NSRange *f0; } TS5;
struct S6 { Y3 f0; char *f1; NSUInteger f2; unsigned *f3; };
@interface C7 : NSObject { __weak NSError * v15; char *v16; unsigned char v17:5; NSArray * v18; struct Unseen *v19; } @property (setter=putp8:) Y3 p8; @property (setter=putp9:, copy) void (^p9)(int); @property (nonatomic, readonly) signed char p10; @property TS5 *p11; @property (atomic, getter=isp12) int (*p12)(void); @end
@interface C7 () @property (setter=putp13:) Y3 **p13; @property struct Unseen *p14; @end
@implementation C7 @dynamic p13; @synthesize p14 = u_p14;
+ (void)m20:(NSNumber *)a0 m21:(double *)a1 m22:(id<NSCopying>)a2  { extern void stop(void) __attribute__((noreturn)); stop(); }
- (oneway void)m23:(const int [2][2])a0  { extern void stop(void) __attribute__((noreturn)); stop(); }
+ (oneway void)m24:(long long)a0 m25:(NSDate *)a1 m26:(id)a2 m27:(NSError *)a3  { extern void stop(void) __attribute__((noreturn)); stop(); }
- (instancetype)m28:(int (*)(int))a0 m29:(__int128)a1  { extern void stop(void) __attribute__((noreturn)); stop(); } @end
@interface C30 : C7 {  } @property (getter=isp31, retain) id<NSCopying> p31; @property const Y2 *p32; @end
@implementation C30 
+ (void)m36:(const struct S6)a0 m37:(NSDate *)a1 m38:(long long)a2 m39:(char * (*)(void))a3  { extern void stop(void) __attribute__((noreturn)); stop(); } @end
@interface C40 : C7 {  } @property (atomic, readonly, strong) NSDate * p41; @property (nonatomic, strong) NSDictionary<NSString *, id> * p42; @end
@implementation C40 
+ (instancetype)m43:(in const int)a0 m44:(id)a1  { extern void stop(void) __attribute__((noreturn)); stop(); }
- (out Y3 **)m45:(NSNumber *)a0  { extern void stop(void) __attribute__((noreturn)); stop(); }
+ (void)m46 { extern void stop(void) __attribute__((noreturn)); stop(); } @end
const char *e1=@encode(const BOOL), *e2=@encode(NSArray *), *e3=@encode(NSArray *), *e4=@encode(id<NSCopying>), *e5=@encode(unsigned *const), *e6=@encode(void (^)(int)), *e7=@encode(SEL), *e8=@encode(NSDictionary<NSString *, id> *), *e9=@encode(NSNumber *), *e10=@encode(NSArray *), *e11=@encode(NSError *), *e12=@encode(const char), *e13=@encode(unsigned int [3]), *e14=@encode(const char [2][2]), *e15=@encode(C30);

static void tell(Class c, const char *n) { unsigned k; unsigned i; Method *m;
 m = class_copyMethodList(c, &k); for (i = 0; i < k; i++) printf("%s - %s %s\n", n, sel_getName(method_getName(m[i])), method_getTypeEncoding(m[i]));
 m = class_copyMethodList(object_getClass(c), &k); for (i = 0; i < k; i++) printf("%s + %s %s\n", n, sel_getName(method_getName(m[i])), method_getTypeEncoding(m[i]));
 objc_property_t *p = class_copyPropertyList(c, &k); for (i = 0; i < k; i++) printf("%s P %s %s\n", n, property_getName(p[i]), property_getAttributes(p[i]));
 Ivar *v = class_copyIvarList(c, &k); for (i = 0; i < k; i++) printf("%s V %s %s %ld\n", n, ivar_getName(v[i]), ivar_getTypeEncoding(v[i]), (long)ivar_getOffset(v[i])); }
int main(void) {
tell([C7 class], "C7");
tell([C30 class], "C30");
tell([C40 class], "C40");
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
return 0; }
