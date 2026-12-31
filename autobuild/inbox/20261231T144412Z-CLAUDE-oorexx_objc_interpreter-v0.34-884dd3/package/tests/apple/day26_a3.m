// -fno-objc-arc   text statistics: threads the old way, NSConditionLock, performSelectorOnMainThread, run loop, distributed work, files, NSData, plists
#import <Foundation/Foundation.h>
#include <ctype.h>
enum { NO_DATA, HAS_DATA };
@interface WorkQueue : NSObject { NSConditionLock *lock; NSMutableArray *items; } - (void)enqueue:(id)x; - (id)dequeue; @end
@implementation WorkQueue
- (id)init { if (self = [super init]) { lock = [[NSConditionLock alloc] initWithCondition:NO_DATA]; items = [NSMutableArray new]; } return self; }
- (void)dealloc { [lock release]; [items release]; [super dealloc]; }
- (void)enqueue:(id)x { [lock lock]; [items addObject:x]; [lock unlockWithCondition:HAS_DATA]; }
- (id)dequeue { [lock lockWhenCondition:HAS_DATA]; id x = [[[items objectAtIndex:0] retain] autorelease]; [items removeObjectAtIndex:0]; [lock unlockWithCondition:[items count] ? HAS_DATA : NO_DATA]; return x; }
@end
@interface Counter : NSObject { WorkQueue *q; NSMutableDictionary *total; int workers, finished; } - (NSDictionary *)countFiles:(NSArray *)f; @end
@implementation Counter
- (NSDictionary *)wordsIn:(NSString *)path {
    NSData *d = [NSData dataWithContentsOfFile:path]; const char *p = [d bytes], *e = p + [d length]; NSCountedSet *s = [[[NSCountedSet alloc] init] autorelease];
    while (p < e) { while (p < e && !isalpha((unsigned char)*p)) p++; const char *b = p; while (p < e && isalpha((unsigned char)*p)) p++; if (p > b) [s addObject:[[[[NSString alloc] initWithBytes:b length:p - b encoding:NSASCIIStringEncoding] autorelease] lowercaseString]]; }
    NSMutableDictionary *r = [NSMutableDictionary dictionary]; NSEnumerator *en = [s objectEnumerator]; id w; while ((w = [en nextObject])) [r setObject:[NSNumber numberWithUnsignedLong:[s countForObject:w]] forKey:w]; return r; }
- (void)worker:(id)arg { NSAutoreleasePool *pool = [[NSAutoreleasePool alloc] init]; id x; while ((x = [q dequeue]) != [NSNull null]) { NSAutoreleasePool *in = [[NSAutoreleasePool alloc] init]; [self performSelectorOnMainThread:@selector(merge:) withObject:[self wordsIn:x] waitUntilDone:NO]; [in release]; } [self performSelectorOnMainThread:@selector(oneDone) withObject:nil waitUntilDone:YES]; [pool release]; }
- (void)merge:(NSDictionary *)d { NSEnumerator *e = [d keyEnumerator]; NSString *k; while ((k = [e nextObject])) [total setObject:[NSNumber numberWithInt:[[total objectForKey:k] intValue] + [[d objectForKey:k] intValue]] forKey:k]; }
- (void)oneDone { finished++; }
- (NSDictionary *)countFiles:(NSArray *)f { int i; q = [[WorkQueue alloc] init]; total = [[NSMutableDictionary alloc] init]; workers = 2; finished = 0; for (i = 0; i < workers; i++) [NSThread detachNewThreadSelector:@selector(worker:) toTarget:self withObject:nil]; NSEnumerator *e = [f objectEnumerator]; id p; while (p = [e nextObject]) [q enqueue:p]; for (i = 0; i < workers; i++) [q enqueue:[NSNull null]];
    while (finished < workers) [[NSRunLoop currentRunLoop] runMode:NSDefaultRunLoopMode beforeDate:[NSDate dateWithTimeIntervalSinceNow:0.1]]; [q release]; q = nil; return [total autorelease]; }
@end
static NSInteger cmp(id a, id b, void *d) { NSInteger r = [[(NSDictionary *)d objectForKey:b] compare:[(NSDictionary *)d objectForKey:a]]; return r ? r : [a compare:b]; }
int main(void) {
    NSAutoreleasePool *pool = [[NSAutoreleasePool alloc] init]; NSFileManager *fm = [NSFileManager defaultManager]; NSString *dir = [NSTemporaryDirectory() stringByAppendingPathComponent:@"words"]; [fm createDirectoryAtPath:dir withIntermediateDirectories:YES attributes:nil error:NULL];
    NSArray *t = [NSArray arrayWithObjects:@"The cat sat. The dog, the cat!", @"A dog\nis not a cat", @"", @"cat cat THE end", nil]; int i; for (i = 0; i < [t count]; i++) [[t objectAtIndex:i] writeToFile:[dir stringByAppendingPathComponent:[NSString stringWithFormat:@"%d.txt", i]] atomically:YES encoding:NSASCIIStringEncoding error:NULL]; [@"no" writeToFile:[dir stringByAppendingPathComponent:@"x.log"] atomically:YES encoding:NSASCIIStringEncoding error:NULL];
    NSMutableArray *files = [NSMutableArray array]; NSDirectoryEnumerator *de = [fm enumeratorAtPath:dir]; NSString *n; while ((n = [de nextObject])) if ([[n pathExtension] isEqual:@"txt"]) [files addObject:[dir stringByAppendingPathComponent:n]]; [files sortUsingSelector:@selector(compare:)];
    Counter *c = [[Counter alloc] init]; NSDictionary *r = [[c countFiles:files] retain]; [c release]; NSArray *k = [[r allKeys] sortedArrayUsingFunction:cmp context:r]; for (i = 0; i < [k count]; i++) printf("%s=%d ", [[k objectAtIndex:i] UTF8String], [[r objectForKey:[k objectAtIndex:i]] intValue]); printf("\n");
    NSString *pl = [dir stringByAppendingPathComponent:@"r.plist"]; printf("%d ", [r writeToFile:pl atomically:YES]); NSDictionary *b = [NSDictionary dictionaryWithContentsOfFile:pl]; printf("%d ", [b isEqualToDictionary:r]); NSString *err = nil; NSPropertyListFormat fmt; NSData *x = [NSPropertyListSerialization dataFromPropertyList:r format:NSPropertyListBinaryFormat_v1_0 errorDescription:&err]; id y = [NSPropertyListSerialization propertyListFromData:x mutabilityOption:NSPropertyListMutableContainers format:&fmt errorDescription:&err]; [y setObject:@"m" forKey:@"new"]; printf("%d %lu %d\n", fmt == NSPropertyListBinaryFormat_v1_0, (unsigned long)[y count] - [r count], err == nil); [r release]; [fm removeItemAtPath:dir error:NULL]; [pool release]; return 0; }
