/* Proxy Apple API - Objective-C Runtime declarations for clang
   syntax checking. Signatures follow Apple's Objective-C Runtime
   reference; no implementation is provided or implied. */
#ifndef PROXY_OBJC_RUNTIME_H
#define PROXY_OBJC_RUNTIME_H

#include <objc/objc.h>

struct objc_method;
typedef struct objc_method *Method;
struct objc_ivar;
typedef struct objc_ivar *Ivar;
typedef struct objc_property *objc_property_t;
struct objc_method_description {
    SEL name;
    char *types;
};

id objc_msgSend(id receiver, SEL selector, ...);
Class objc_getClass(const char *name);
Class objc_lookUpClass(const char *name);
Class objc_getMetaClass(const char *name);
int objc_getClassList(Class *buffer, int bufferCount);
Class *objc_copyClassList(unsigned int *outCount);
Protocol *objc_getProtocol(const char *name);

const char *class_getName(Class cls);
Class class_getSuperclass(Class cls);
BOOL class_isMetaClass(Class cls);
BOOL class_respondsToSelector(Class cls, SEL selector);
Method class_getInstanceMethod(Class cls, SEL selector);
Method class_getClassMethod(Class cls, SEL selector);
Method *class_copyMethodList(Class cls, unsigned int *outCount);
BOOL class_addMethod(Class cls, SEL selector, IMP implementation,
                     const char *types);
Ivar *class_copyIvarList(Class cls, unsigned int *outCount);
BOOL class_conformsToProtocol(Class cls, Protocol *protocol);

SEL sel_registerName(const char *name);
const char *sel_getName(SEL selector);
BOOL sel_isEqual(SEL lhs, SEL rhs);

SEL method_getName(Method method);
const char *method_getTypeEncoding(Method method);
IMP method_getImplementation(Method method);

struct objc_method_description *protocol_copyMethodDescriptionList(
    Protocol *protocol, BOOL isRequiredMethod, BOOL isInstanceMethod,
    unsigned int *outCount);

Class object_getClass(id object);
const char *object_getClassName(id object);

#endif
