#import <stdio.h>
#import <objc/runtime.h>
#import <Foundation/Foundation.h>
enum E1 : NSUInteger { E1a, E1b };
typedef enum E1 *const Y2;
typedef union { enum E1 *f0; Y2 *f1; const double f2; enum E1 f3[4][2]; } TS3;
@protocol P4 @property Y2 p5; @optional @property struct Unseen *p6; @property (atomic) TS3 p7; @end
@protocol P8 <NSCopying, P4> @property void (*p9)(char *, double); @optional @property Class p10; @property (nonatomic, unsafe_unretained) NSDictionary<NSString *, id> * p11; @end
@interface C12 : NSObject <P8> {  } @property (nonatomic, copy) id p13; @property (setter=putp14:) struct Unseen *p14; @end
@implementation C12 { __weak NSString * v15; __weak NSError * v16; enum E1 v17[3][2]; } @synthesize p13 = _p13;
- (void)m18:(void (^)(void))a0  { extern void stop(void) __attribute__((noreturn)); stop(); }
- (void)m19:(in struct Unseen *)a0 m20:(const TS3)a1  { extern void stop(void) __attribute__((noreturn)); stop(); }
- (void)m21:(unsigned int **)a0  { extern void stop(void) __attribute__((noreturn)); stop(); } @end
@interface C22 : C12 <P8, P4> { __unsafe_unretained NSDictionary<NSString *, id> * v30; __weak id v31; __weak NSObject<NSCopying> * v32; __unsafe_unretained NSDictionary<NSString *, id> * v33; } @property (nonatomic, readonly, unsafe_unretained) NSDictionary<NSString *, id> * p23; @property (strong) NSObject<NSCopying> * p24; @property (readonly, retain) NSString * p25; @property TS3 p26; @end
@interface C22 () { double v29; } @property (atomic, weak) id p27; @property (nonatomic, readonly, getter=isp28, unsafe_unretained) NSArray * p28; @end
@implementation C22 @synthesize p23;
- (oneway void)m34:(NSMutableArray<NSString *> *)a0  { extern void stop(void) __attribute__((noreturn)); stop(); }
- (instancetype)m35 { extern void stop(void) __attribute__((noreturn)); stop(); }
- (NSString *)m36:(id)a0 m37:(NSError *)a1 m38:(id)a2 m39:(const unsigned char [])a3  { extern void stop(void) __attribute__((noreturn)); stop(); }
- (NSArray *)m40 { extern void stop(void) __attribute__((noreturn)); stop(); } @end
@interface C41 : C22 <P4> { __strong NSDate * v46; id v47; void (*v48)(void); } @property (nonatomic, readonly) CGFloat *p42; @end
@implementation C41 { Y2 *v49; __unsafe_unretained NSArray * v50; double v51[3][2]; } @synthesize p42 = _p42;
- (out Y2 **)m52:(NSDictionary<NSString *, id> *)a0 m53:(TS3)a1 m54:(NSError *)a2  { extern void stop(void) __attribute__((noreturn)); stop(); }
- (void)m55:(NSString *)a0  { extern void stop(void) __attribute__((noreturn)); stop(); }
- (struct Unseen *)m56:(NSMutableString *)a0 m57:(unsigned int [])a1  { extern void stop(void) __attribute__((noreturn)); stop(); }
- (const char * (*)(char *, double))m58:(const char * (*)(char *, double))a0 m59:(const char * (*)(char *, double))a1 m60:(const NSRange)a2 m61:(NSError *)a3  { extern void stop(void) __attribute__((noreturn)); stop(); } @end
const char *e1=@encode(void (*)(int)), *e2=@encode(NSError *), *e3=@encode(char * (*)(void)), *e4=@encode(const char *), *e5=@encode(void (^)(id, BOOL *)), *e6=@encode(const long long [3]), *e7=@encode(C41);

static void tell(Class c, const char *n) { unsigned k; unsigned i; Method *m;
 m = class_copyMethodList(c, &k); for (i = 0; i < k; i++) printf("%s - %s %s\n", n, sel_getName(method_getName(m[i])), method_getTypeEncoding(m[i]));
 m = class_copyMethodList(object_getClass(c), &k); for (i = 0; i < k; i++) printf("%s + %s %s\n", n, sel_getName(method_getName(m[i])), method_getTypeEncoding(m[i]));
 objc_property_t *p = class_copyPropertyList(c, &k); for (i = 0; i < k; i++) printf("%s P %s %s\n", n, property_getName(p[i]), property_getAttributes(p[i]));
 Ivar *v = class_copyIvarList(c, &k); for (i = 0; i < k; i++) printf("%s V %s %s %ld\n", n, ivar_getName(v[i]), ivar_getTypeEncoding(v[i]), (long)ivar_getOffset(v[i])); }
int main(void) {
tell([C12 class], "C12");
tell([C22 class], "C22");
tell([C41 class], "C41");
printf("E e1 %s\n", e1);
printf("E e2 %s\n", e2);
printf("E e3 %s\n", e3);
printf("E e4 %s\n", e4);
printf("E e5 %s\n", e5);
printf("E e6 %s\n", e6);
printf("E e7 %s\n", e7);
return 0; }
