#import <stdio.h>
#import <objc/runtime.h>
#import <Foundation/Foundation.h>
typedef enum : short { E1a, E1b } TE1;
struct S2 { __int128 f0; CGFloat f1; int (*f2)(int); unsigned int f3; TE1 f4; struct S2 *link; struct { int in1; const signed char *in2; }; };
@protocol P3  @optional @property (atomic) char * (*p4)(void); @property (atomic, weak) NSString * p5; @property (copy) NSNumber * p6; @end
@interface C7 : NSObject <P3> { NSUInteger **v14; struct Unseen *v15; } @property (atomic, retain) NSDictionary<NSString *, id> * p8; @property (nonatomic, getter=isp9, setter=putp9:, copy) void (^p9)(int); @property (atomic, readonly, unsafe_unretained) NSObject<NSCopying> * p10; @property (atomic) const char *p11; @property (atomic, getter=isp12, strong) NSNumber * p12; @end
@implementation C7 
 @end
@interface C16 : C7 <P3> { signed char v20[1][2]; __unsafe_unretained id v21; TE1 v22; } @property (atomic, readonly) CGPoint p17; @end
@interface C16 () @property (nonatomic, retain) NSMutableString * p18; @property (readonly, copy) void (^p19)(int); @end
@implementation C16 
- (instancetype)m23:(id<NSCopying>)a0 m24:(const unsigned)a1 m25:(struct Unseen *)a2  { extern void stop(void) __attribute__((noreturn)); stop(); }
- (oneway void)m26:(void (^)(int))a0 m27:(const NSComparisonResult **)a1 m28:(void (^)(id, BOOL *))a2 m29:(signed char)a3  { extern void stop(void) __attribute__((noreturn)); stop(); }
- (id)m30:(id<NSCopying>)a0 m31:(NSDictionary<NSString *, id> *)a1  { extern void stop(void) __attribute__((noreturn)); stop(); } @end
@interface C32 : C16 <P3> { unsigned long long *v39; TE1 v40[3]; } @property (atomic, strong) NSNumber * p33; @property (readonly) CGFloat p34; @property (getter=isp35, unsafe_unretained) NSMutableArray<NSString *> * p35; @property (atomic) SEL p36; @end
@implementation C32 
- (void)m41:(void (^)(int))a0 m42:(double)a1  { extern void stop(void) __attribute__((noreturn)); stop(); }
+ (instancetype)m43:(const unsigned short [2][2])a0 m44:(NSNumber *)a1 m45:(struct S2)a2 m46:(id<NSCopying>)a3  { extern void stop(void) __attribute__((noreturn)); stop(); }
+ (NSUInteger *const)m47 { extern void stop(void) __attribute__((noreturn)); stop(); }
- (id)m48:(int (*)(void))a0  { extern void stop(void) __attribute__((noreturn)); stop(); }
+ (instancetype)m49:(NSNumber *)a0  { extern void stop(void) __attribute__((noreturn)); stop(); } @end
const char *e1=@encode(struct S2), *e2=@encode(NSMutableString *), *e3=@encode(const id), *e4=@encode(NSMutableArray<NSString *> *), *e5=@encode(NSDictionary<NSString *, id> *), *e6=@encode(void (^)(void)), *e7=@encode(SEL), *e8=@encode(struct S2), *e9=@encode(C7);

static void tell(Class c, const char *n) { unsigned k; unsigned i; Method *m;
 m = class_copyMethodList(c, &k); for (i = 0; i < k; i++) printf("%s - %s %s\n", n, sel_getName(method_getName(m[i])), method_getTypeEncoding(m[i]));
 m = class_copyMethodList(object_getClass(c), &k); for (i = 0; i < k; i++) printf("%s + %s %s\n", n, sel_getName(method_getName(m[i])), method_getTypeEncoding(m[i]));
 objc_property_t *p = class_copyPropertyList(c, &k); for (i = 0; i < k; i++) printf("%s P %s %s\n", n, property_getName(p[i]), property_getAttributes(p[i]));
 Ivar *v = class_copyIvarList(c, &k); for (i = 0; i < k; i++) printf("%s V %s %s %ld\n", n, ivar_getName(v[i]), ivar_getTypeEncoding(v[i]), (long)ivar_getOffset(v[i])); }
int main(void) {
tell([C7 class], "C7");
tell([C16 class], "C16");
tell([C32 class], "C32");
printf("E e1 %s\n", e1);
printf("E e2 %s\n", e2);
printf("E e3 %s\n", e3);
printf("E e4 %s\n", e4);
printf("E e5 %s\n", e5);
printf("E e6 %s\n", e6);
printf("E e7 %s\n", e7);
printf("E e8 %s\n", e8);
printf("E e9 %s\n", e9);
return 0; }
