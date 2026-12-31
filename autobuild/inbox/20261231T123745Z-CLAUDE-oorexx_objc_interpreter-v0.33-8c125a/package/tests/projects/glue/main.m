#import <Foundation/Foundation.h>
#include "tally.h"
#include <stdlib.h>
#include <stdio.h>
int count_words(TallyRef, const char *); extern long most(ConstTallyRef); const char *label(long); extern int depth;
@interface Counter : NSObject { TallyRef tally; } @property (nonatomic, readonly) TallyRef tally; @property (nonatomic, readonly) NSString *title; - (id)initWithTally:(TallyRef)t; - (Counter *)feed:(NSString *)s; @end
@implementation Counter @synthesize tally; - (id)initWithTally:(TallyRef)t { if ((self = [super init])) tally = TallyRetain(t); return self; } - (void)dealloc { TallyRelease(tally); [super dealloc]; } - (NSString *)title { return [TallyName(tally) uppercaseString]; } - (Counter *)feed:(NSString *)s { count_words(tally, [s UTF8String]); return self; } @end
static void line(const char *k, long n, void *c) { printf("%s*%ld ", k, n); }
int main(void) { NSAutoreleasePool *pool = [NSAutoreleasePool new]; TallyRef t = TallyCreate("words"); Counter *c = [[Counter alloc] initWithTally:t], *d = [[Counter alloc] initWithTally:t]; TallyRelease(t); [[c feed:@"The cat, the hat. THE END"] feed:@"cats and hats"]; TallyEach(c.tally, line, NULL); printf("\n%ld %ld %s %s\n", most([d tally]), TallyGet(t, "cats"), label(most(t)), label(TallyGet(t, "zzz"))); char *s = TallyCopyText(t); printf("%s\n", s); free(s); printf("%s %d %d %d\n", [c.title UTF8String], depth, shared_buffer[6], shared_buffer[3]); [c release]; printf("%d ", tally_live); [d release]; printf("%d\n", tally_live); [pool drain]; return 0; }
