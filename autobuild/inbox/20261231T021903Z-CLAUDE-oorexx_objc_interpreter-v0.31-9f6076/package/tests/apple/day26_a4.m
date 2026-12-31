// -fno-objc-arc   matrix and vector classes, class cluster with a placeholder, retainCount overridden singleton, struct returns, ivars @public, forwarding
#import <Foundation/Foundation.h>
#include <math.h>
#include <objc/runtime.h>
#include <string.h>
typedef struct { double x, y, z; } Vec3; typedef struct { int r, c; } Dim;
static inline Vec3 V(double x, double y, double z) { Vec3 v = { x, y, z }; return v; }
@interface Matrix : NSObject <NSCopying, NSMutableCopying> + (id)matrixWithRows:(int)r columns:(int)c values:(double)first, ...; + (id)identity:(int)n; - (id)initWithDim:(Dim)d data:(const double *)p; - (Dim)dim; - (double)at:(int)r :(int)c; - (Matrix *)times:(Matrix *)m; - (Matrix *)transposed; - (Vec3)transform:(Vec3)v; - (double)determinant; @end
@interface MutableMatrix : Matrix - (void)set:(double)v at:(int)r :(int)c; @end
@interface _DenseMatrix : MutableMatrix { @public Dim dim; double *data; BOOL frozen; } @end @interface _Identity : Matrix { int n; } - (id)initWithSize:(int)k; @end @interface _Placeholder : Matrix @end
static _Placeholder *thePlaceholder;
@implementation Matrix
+ (id)allocWithZone:(NSZone *)z { if (self == [Matrix class]) { if (!thePlaceholder) thePlaceholder = (id)NSAllocateObject([_Placeholder class], 0, z); return thePlaceholder; } if (self == [MutableMatrix class]) return NSAllocateObject([_DenseMatrix class], 0, z); return [super allocWithZone:z]; }
+ (id)matrixWithRows:(int)r columns:(int)c values:(double)first, ... { double *p = malloc(sizeof(double) * r * c); va_list l; int i; va_start(l, first); p[0] = first; for (i = 1; i < r * c; i++) p[i] = va_arg(l, double); va_end(l); Dim d = { r, c }; id m = [[self alloc] initWithDim:d data:p]; free(p); return [m autorelease]; }
+ (id)identity:(int)n { return [[[_Identity alloc] initWithSize:n] autorelease]; }
- (id)initWithDim:(Dim)d data:(const double *)p { [self doesNotRecognizeSelector:_cmd]; return nil; }
- (Dim)dim { Dim d = { 0, 0 }; return d; } - (double)at:(int)r :(int)c { return 0; }
- (Matrix *)times:(Matrix *)m { Dim a = [self dim], b = [m dim]; NSParameterAssert(a.c == b.r); Dim d = { a.r, b.c }; double *p = calloc(a.r * b.c, sizeof *p); int i, j, k; for (i = 0; i < a.r; i++) for (j = 0; j < b.c; j++) for (k = 0; k < a.c; k++) p[i * b.c + j] += [self at:i :k] * [m at:k :j]; Matrix *r = [[Matrix alloc] initWithDim:d data:p]; free(p); return [r autorelease]; }
- (Matrix *)transposed { Dim a = [self dim], d = { a.c, a.r }; MutableMatrix *m = [[MutableMatrix alloc] initWithDim:d data:NULL]; int i, j; for (i = 0; i < a.r; i++) for (j = 0; j < a.c; j++) [m set:[self at:i :j] at:j :i]; return [m autorelease]; }
- (Vec3)transform:(Vec3)v { double in[3] = { v.x, v.y, v.z }, out[3] = { 0 }; int i, j; for (i = 0; i < 3; i++) for (j = 0; j < 3; j++) out[i] += [self at:i :j] * in[j]; return *(Vec3 *)out; }
- (double)determinant { Dim d = [self dim]; if (d.r != d.c) return 0.0 / 0.0; MutableMatrix *m = [self mutableCopy]; double det = 1; int i, j, k; for (i = 0; i < d.r; i++) { int p = i; for (j = i + 1; j < d.r; j++) if (fabs([m at:j :i]) > fabs([m at:p :i])) p = j; if ([m at:p :i] == 0) { det = 0; break; } if (p != i) { det = -det; for (k = 0; k < d.c; k++) { double t = [m at:i :k]; [m set:[m at:p :k] at:i :k]; [m set:t at:p :k]; } } det *= [m at:i :i]; for (j = i + 1; j < d.r; j++) { double f = [m at:j :i] / [m at:i :i]; for (k = i; k < d.c; k++) [m set:[m at:j :k] - f * [m at:i :k] at:j :k]; } } [m release]; return det; }
- (id)copyWithZone:(NSZone *)z { return [self retain]; }
- (id)mutableCopyWithZone:(NSZone *)z { Dim d = [self dim]; MutableMatrix *m = [[MutableMatrix allocWithZone:z] initWithDim:d data:NULL]; int i, j; for (i = 0; i < d.r; i++) for (j = 0; j < d.c; j++) [m set:[self at:i :j] at:i :j]; return m; }
- (BOOL)isEqual:(id)o { if (![o isKindOfClass:[Matrix class]]) return NO; Dim a = [self dim], b = [o dim]; if (memcmp(&a, &b, sizeof a)) return NO; int i, j; for (i = 0; i < a.r; i++) for (j = 0; j < a.c; j++) if ([self at:i :j] != [o at:i :j]) return NO; return YES; }
- (NSUInteger)hash { return [self dim].r * 31 + [self dim].c; }
- (NSString *)description { NSMutableString *s = [NSMutableString string]; Dim d = [self dim]; int i, j; for (i = 0; i < d.r; i++) { [s appendString:i ? @" / " : @"["]; for (j = 0; j < d.c; j++) [s appendFormat:j ? @" %g" : @"%g", [self at:i :j]]; } [s appendString:@"]"]; return s; }
@end
@implementation MutableMatrix - (void)set:(double)v at:(int)r :(int)c { [self doesNotRecognizeSelector:_cmd]; } @end
@implementation _Placeholder - (id)initWithDim:(Dim)d data:(const double *)p { _DenseMatrix *m = [[_DenseMatrix alloc] initWithDim:d data:p]; m->frozen = YES; return (id)m; } - (id)retain { return self; } - (oneway void)release { } - (id)autorelease { return self; } - (NSUInteger)retainCount { return NSUIntegerMax; } @end
@implementation _DenseMatrix - (id)initWithDim:(Dim)d data:(const double *)p { dim = d; data = calloc(d.r * d.c, sizeof(double)); if (p) memcpy(data, p, sizeof(double) * d.r * d.c); return self; } - (void)dealloc { free(data); [super dealloc]; } - (Dim)dim { return dim; } - (double)at:(int)r :(int)c { NSAssert2(r < dim.r && c < dim.c, @"(%d,%d) is outside", r, c); return data[r * dim.c + c]; } - (void)set:(double)v at:(int)r :(int)c { if (frozen) [NSException raise:NSInternalInconsistencyException format:@"immutable"]; data[r * dim.c + c] = v; } @end
@implementation _Identity - (id)initWithSize:(int)k { if (self = [super init]) n = k; return self; } - (Dim)dim { Dim d = { n, n }; return d; } - (double)at:(int)r :(int)c { return r == c; } @end
#define SHOW(x) printf("%s = %s\n", #x, [[x description] UTF8String])
int main(void) { NSAutoreleasePool *pool = [NSAutoreleasePool new];
    Matrix *a = [Matrix matrixWithRows:2 columns:3 values:1., 2., 3., 4., 5., 6.], *t = [a transposed]; SHOW(a); SHOW(t); SHOW([a times:t]); printf("%d %d\n", [[a times:[Matrix identity:3]] isEqual:a], [a copy] == a); [a release];
    Matrix *r = [Matrix matrixWithRows:3 columns:3 values:0., -1., 0., 1., 0., 0., 0., 0., 2.]; Vec3 v = [r transform:V(1, 2, 3)]; printf("%g %g %g %g\n", v.x, v.y, v.z, [r transform:v].y); printf("%g %g\n", [r determinant], [[a times:t] determinant]);
    @try { [(MutableMatrix *)a set:1 at:0 :0]; } @catch (NSException *e) { printf("%s\n", [[e reason] UTF8String]); } @try { [a times:a]; } @catch (NSException *e) { printf("%s\n", [[e name] UTF8String]); } @try { [a at:5 :5]; } @catch (NSException *e) { printf("%s\n", [[e reason] UTF8String]); } printf("%s %d\n", object_getClassName(a), [thePlaceholder retainCount] == NSUIntegerMax);
    [pool drain]; return 0; }
