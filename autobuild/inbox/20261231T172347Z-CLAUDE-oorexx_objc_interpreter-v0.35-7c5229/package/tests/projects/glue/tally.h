#ifndef TALLY_H
#define TALLY_H
#include <stddef.h>
#ifdef __OBJC__
@class NSString;
#endif
#ifdef __cplusplus
extern "C" {
#endif
typedef struct Tally *TallyRef; typedef const struct Tally *ConstTallyRef;
enum { TallyMax = 4 }; extern int tally_live; extern const char *tally_labels[]; extern int shared_buffer[8];
TallyRef TallyCreate(const char *name); TallyRef TallyRetain(TallyRef); void TallyRelease(TallyRef); void TallyAdd(TallyRef, const char *key, long n); long TallyGet(ConstTallyRef, const char *key);
void TallyEach(ConstTallyRef, void (*f)(const char *, long, void *), void *); char *TallyCopyText(ConstTallyRef);
#ifdef __OBJC__
NSString *TallyName(ConstTallyRef) __attribute__((pure));
#endif
#ifdef __cplusplus
}
#endif
#endif
