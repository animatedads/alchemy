#import <stdio.h>
#import <objc/runtime.h>
#import <Foundation/Foundation.h>
struct S1 { SEL f0; NSRange *f1; struct S1 *link; };
typedef struct { const struct S1 f0; } TS2;
typedef struct S3 { const unsigned short f0; long *f1; struct { int in1; unsigned long in2[4]; }; } TS3;
typedef unsigned char Y4;
typedef enum : unsigned char { E5a, E5b } TE5;
typedef union { unsigned char f0; const NSUInteger (*f1)[3]; long long f2; } TS6;
@protocol P7    @end
@protocol P8 <NSCopying> @property (nonatomic, strong) NSObject<NSCopying> * p9; @optional @property (nonatomic, readonly, getter=isp10, unsafe_unretained) NSDate * p10; @end
@protocol P11 @property (weak) NSDate * p12; @optional @property (copy) NSNumber * p13; @end
@interface C14 : NSObject <P11> { const CGPoint v21; SEL v22; CGRect v23; struct Unseen *v24; } @property (retain) id<NSCopying> p15; @property (setter=putp16:, weak) NSError * p16; @property (readonly, strong) NSObject<NSCopying> * p17; @property (atomic, strong) NSError * p18; @end
@interface C14 () @property (weak) NSError * p19; @property (atomic) SEL p20; @end
@implementation C14 
+ (oneway void)m25 { extern void stop(void) __attribute__((noreturn)); stop(); }
+ (unsigned)m26:(void (^)(id, BOOL *))a0 m27:(NSDictionary<NSString *, id> *)a1  { extern void stop(void) __attribute__((noreturn)); stop(); }
- (NSInteger)m28:(struct S1)a0 m29:(struct S1)a1  { extern void stop(void) __attribute__((noreturn)); stop(); }
- (oneway void)m30:(unsigned int)a0 m31:(unsigned char [3])a1 m32:(void (^)(int))a2 m33:(TE5)a3  { extern void stop(void) __attribute__((noreturn)); stop(); } @end
@interface C34 : C14 <P8, P11> { __strong NSObject<NSCopying> * v43; } @property (nonatomic) const char * (*p35)(char *, double); @property (nonatomic, strong) NSError * p36; @property (atomic) struct S1 p37; @property (nonatomic, copy) NSObject<NSCopying> * p38; @property (atomic, strong) NSMutableString * p39; @end
@implementation C34 @synthesize p39; @dynamic p38;
+ (oneway void)m44:(out TE5)a0 m45:(const NSComparisonResult *)a1 m46:(const TE5)a2  { extern void stop(void) __attribute__((noreturn)); stop(); }
- (instancetype)m47 { extern void stop(void) __attribute__((noreturn)); stop(); }
- (instancetype)m48:(const unsigned short [])a0 m49:(id)a1 m50:(id<NSCopying>)a2 m51:(unsigned char)a3  { extern void stop(void) __attribute__((noreturn)); stop(); } @end
@interface C52 : NSObject { __unsafe_unretained NSDate * v60; __weak NSString * v61; __strong NSMutableArray<NSString *> * v62; unsigned v63; SEL v64; } @property (copy) NSNumber * p53; @property (atomic) Y4 p54; @property (readonly, strong) NSDictionary<NSString *, id> * p55; @property (setter=putp56:, copy) void (^p56)(int); @property struct Unseen *p57; @end
@implementation C52 @synthesize p56 = u_p56;
 @end
const char *e1=@encode(NSArray *), *e2=@encode(NSMutableArray<NSString *> *), *e3=@encode(const CGPoint *const), *e4=@encode(NSError *), *e5=@encode(const char * (*)(int)), *e6=@encode(TS6), *e7=@encode(Y4), *e8=@encode(C52);

static void tell(Class c, const char *n) { unsigned k; unsigned i; Method *m;
 m = class_copyMethodList(c, &k); for (i = 0; i < k; i++) printf("%s - %s %s\n", n, sel_getName(method_getName(m[i])), method_getTypeEncoding(m[i]));
 m = class_copyMethodList(object_getClass(c), &k); for (i = 0; i < k; i++) printf("%s + %s %s\n", n, sel_getName(method_getName(m[i])), method_getTypeEncoding(m[i]));
 objc_property_t *p = class_copyPropertyList(c, &k); for (i = 0; i < k; i++) printf("%s P %s %s\n", n, property_getName(p[i]), property_getAttributes(p[i]));
 Ivar *v = class_copyIvarList(c, &k); for (i = 0; i < k; i++) printf("%s V %s %s %ld\n", n, ivar_getName(v[i]), ivar_getTypeEncoding(v[i]), (long)ivar_getOffset(v[i])); }
int main(void) {
tell([C14 class], "C14");
tell([C34 class], "C34");
tell([C52 class], "C52");
printf("E e1 %s\n", e1);
printf("E e2 %s\n", e2);
printf("E e3 %s\n", e3);
printf("E e4 %s\n", e4);
printf("E e5 %s\n", e5);
printf("E e6 %s\n", e6);
printf("E e7 %s\n", e7);
printf("E e8 %s\n", e8);
return 0; }
