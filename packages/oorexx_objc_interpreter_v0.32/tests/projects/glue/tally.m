#import <Foundation/Foundation.h>
#include "tally.h"
#include <stdlib.h>
#include <string.h>
int tally_live; const char *tally_labels[] = { "none", "one", "many" }; int shared_buffer[8];
struct Tally { int rc; NSString *name; NSCountedSet *dummy; NSMutableDictionary *d; };
static NSString *text(const char *s) { return [NSString stringWithUTF8String:s]; }
TallyRef TallyCreate(const char *n) { TallyRef t = calloc(1, sizeof *t); t->rc = 1; t->name = [text(n) copy]; t->d = [[NSMutableDictionary alloc] init]; tally_live++; return t; }
TallyRef TallyRetain(TallyRef t) { if (t) t->rc++; return t; }
void TallyRelease(TallyRef t) { if (!t || --t->rc) return; [t->name release]; [t->d release]; free(t); tally_live--; }
void TallyAdd(TallyRef t, const char *k, long n) { NSAutoreleasePool *p = [NSAutoreleasePool new]; NSString *s = text(k); [t->d setObject:[NSNumber numberWithLong:[[t->d objectForKey:s] longValue] + n] forKey:s]; [p release]; }
long TallyGet(ConstTallyRef t, const char *k) { return [[t->d objectForKey:text(k)] longValue]; } NSString *TallyName(ConstTallyRef t) { return t->name; }
void TallyEach(ConstTallyRef t, void (*f)(const char *, long, void *), void *c) { for (NSString *k in [[t->d allKeys] sortedArrayUsingSelector:@selector(compare:)]) f([k UTF8String], [[t->d objectForKey:k] longValue], c); }
static void line(const char *k, long n, void *c) { [(NSMutableString *)c appendFormat:@"%s=%ld;", k, n]; }
char *TallyCopyText(ConstTallyRef t) { NSAutoreleasePool *p = [[NSAutoreleasePool alloc] init]; NSMutableString *s = [NSMutableString stringWithFormat:@"%@:", TallyName(t)]; TallyEach(t, line, s); char *r = strdup([s UTF8String]); [p drain]; return r; }
