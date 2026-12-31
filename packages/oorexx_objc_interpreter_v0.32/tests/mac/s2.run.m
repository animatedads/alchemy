#import <stdio.h>
#import <objc/runtime.h>
#import <Foundation/Foundation.h>
typedef const char *CStr; typedef CStr *CStrs; typedef const struct Rec { int a; } CRec; typedef struct { union { int i; double d; }; struct { short s; } in; enum { zz1 } kind; } Mix; typedef struct { int n; char rest[]; } Flex; typedef struct { int m[2][3]; id __unsafe_unretained o; Class k; SEL s; void (*f)(int); void *p; void (^__unsafe_unretained b)(void); NSString *__unsafe_unretained t; const char *w; unsigned char *u; _Bool *z; long double ld; unsigned long long a:40; } Many;
typedef enum { neg = -1, pos } Sgn; typedef enum : NSInteger { x1 } Big; typedef enum : NSUInteger { x2 } Opt; typedef int Grid[2][2]; typedef NSString *Name; typedef id<NSCopying> Key; typedef void (^Done)(BOOL, NSError *); typedef struct _opaque *Opaque;
@protocol Eater <NSObject> @property (nonatomic, copy, readonly) NSString *food; @property int weight; - (void)eat:(int)n; @optional @property (nonatomic) BOOL full; @end
@protocol Loud @property int volume; @property (readonly) const char *cry; @end
@interface Animal : NSObject <Eater> { @public CStr a; CStrs b; CRec c; const CRec *d; Mix e; Flex *f; Many g; @private Grid h; Name i; Key j; Done k; Opaque l; Sgn m; Big n; Opt o; short p; char q; unsigned char r[3]; NSRange s; CGRect t; NSArray<NSString *> *u; NSDictionary<NSString *, NSNumber *> *v; __unsafe_unretained id w; NSMutableArray<id<Eater>> *x; struct { int a, b; } y; }
@end
@interface Animal () @property (nonatomic, readwrite, copy) NSString *food; @property (nonatomic, copy) Done done; @property (nonatomic, readonly) NSArray<NSString *> *list; @property (nonatomic, assign) CGRect frame; @property (nonatomic, assign, getter=isShy) BOOL shy; @end
@implementation Animal { int extra; char last; }
@synthesize food = _food, weight = _w8;
- (void)eat:(int)n { } - (BOOL)full { return NO; } - (void)setFull:(BOOL)f { }
- (void)a:(CStr)x b:(CStrs)y c:(CRec)z d:(const CRec *)u e:(Mix)v f:(Flex *)w { }
- (Many)g:(Many *)x h:(Grid)y i:(Name)z j:(Key)u k:(Done)v l:(Opaque)w { Many m; return m; }
- (Sgn)m:(Sgn)a n:(Big)b o:(Opt)c p:(Sgn *)d q:(const Sgn *)e r:(Name *)f { return a; }
- (NSRange)s:(CGRect)a t:(NSError **)b u:(NSArray<NSString *> *)c v:(void (^)(id, NSUInteger, BOOL *))d w:(NSComparisonResult)e { NSRange r; return r; }
- (id<Eater>)x:(NSZone *)z y:(NSError *__autoreleasing *)e z:(char)c { return self; }
+ (instancetype)animal { return 0; } + (void)load2:(unsigned)n { } - (void)dealloc { }
@end
@interface Dog : Animal <Loud> { char bark; } @property (nonatomic, strong) Animal *friend1; @property (nonatomic, weak) id<Loud> boss; @property (atomic, copy) NSMutableString *tag; @property (nonatomic) Name nick; @property (nonatomic, assign) const char *raw; @property (nonatomic, strong) NSNumber *num; @property (nonatomic) NSInteger count; @end
@implementation Dog @synthesize volume, cry = yell; @end
const char *e1=@encode(CStr), *e2=@encode(CStrs), *e3=@encode(CRec), *e4=@encode(CRec *), *e5=@encode(Mix), *e6=@encode(Flex), *e7=@encode(Many), *e8=@encode(Grid), *e9=@encode(Name), *e10=@encode(Done), *e11=@encode(Opaque), *e12=@encode(Sgn), *e13=@encode(Big), *e14=@encode(NSRange), *e15=@encode(CGRect), *e16=@encode(NSUInteger), *e17=@encode(BOOL *), *e18=@encode(const Name), *e19=@encode(unsigned char), *e20=@encode(CGPoint[3]), *e21=@encode(const char[4]), *e22=@encode(struct { int a; }), *e23=@encode(Animal), *e24=@encode(void (*)(int)), *e25=@encode(NSRange *), *e26=@encode(const NSRange *), *e27=@encode(Many *), *e28=@encode(Flex *), *e29=@encode(float *const), *e30=@encode(short);

static void tell(Class c, const char *n) { unsigned k; unsigned i; Method *m;
 m = class_copyMethodList(c, &k); for (i = 0; i < k; i++) printf("%s - %s %s\n", n, sel_getName(method_getName(m[i])), method_getTypeEncoding(m[i]));
 m = class_copyMethodList(object_getClass(c), &k); for (i = 0; i < k; i++) printf("%s + %s %s\n", n, sel_getName(method_getName(m[i])), method_getTypeEncoding(m[i]));
 objc_property_t *p = class_copyPropertyList(c, &k); for (i = 0; i < k; i++) printf("%s P %s %s\n", n, property_getName(p[i]), property_getAttributes(p[i]));
 Ivar *v = class_copyIvarList(c, &k); for (i = 0; i < k; i++) printf("%s V %s %s %ld\n", n, ivar_getName(v[i]), ivar_getTypeEncoding(v[i]), (long)ivar_getOffset(v[i])); }
int main(void) {
tell([Animal class], "Animal");
tell([Dog class], "Dog");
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
return 0; }
