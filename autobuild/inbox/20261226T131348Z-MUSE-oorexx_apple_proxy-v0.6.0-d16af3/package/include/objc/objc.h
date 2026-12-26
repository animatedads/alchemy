/* Proxy Apple API - minimal Objective-C base types for clang
   syntax checking on Linux. Not Apple headers. Architecture:
   Tom Dyer. Code: Muse (Muse Spark 1.3). */
#ifndef PROXY_OBJC_OBJC_H
#define PROXY_OBJC_OBJC_H

typedef signed char BOOL;
#define YES ((BOOL)1)
#define NO ((BOOL)0)

struct objc_object;
struct objc_class;
struct objc_selector;
typedef struct objc_object *id;
typedef struct objc_class *Class;
typedef struct objc_selector *SEL;
@class Protocol;
typedef id (*IMP)(id, SEL, ...);

#ifndef nil
#define nil ((id)0)
#endif
#ifndef Nil
#define Nil ((Class)0)
#endif

#endif
