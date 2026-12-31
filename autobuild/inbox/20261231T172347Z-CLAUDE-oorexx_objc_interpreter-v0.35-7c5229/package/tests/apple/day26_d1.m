// -fno-objc-arc  NSArchiver and NSUnarchiver, value by value
#import <Foundation/Foundation.h>
#include <stdlib.h>
#include <string.h>
typedef struct { short x; double y; char tag[4]; } Rec;
@interface Shape : NSObject <NSCoding> { @protected NSString *name; float w, h; int pts[4]; NSRange r; id owner; char *note; BOOL on; } @property (assign) id owner; @property (copy) NSString *name; + (id)shape:(NSString *)n; @end
@interface Group : Shape { NSMutableArray *kids; long long big; unsigned char raw[5]; } - (void)add:(Shape *)s; - (NSArray *)kids; @end
@implementation Shape @synthesize owner, name;
+ (void)initialize { [self setVersion:self == [Shape class] ? 2 : 5]; }
+ (id)shape:(NSString *)n { Shape *s = [[self new] autorelease]; s.name = n; s->w = [n length] / 4.0f; s->h = 7; for (int i = 0; i < 4; i++) s->pts[i] = i * i - 3; s->r = NSMakeRange(3, 9); s->note = strdup([n UTF8String]); s->on = YES; return s; }
- (void)dealloc { [name release]; free(note); [super dealloc]; }
- (void)encodeWithCoder:(NSCoder *)c { if ([c allowsKeyedCoding]) printf("keyed? "); [c encodeObject:name]; [c encodeValuesOfObjCTypes:"ff", &w, &h]; [c encodeArrayOfObjCType:@encode(int) count:4 at:pts]; [c encodeValueOfObjCType:@encode(NSRange) at:&r]; [c encodeConditionalObject:owner]; [c encodeValueOfObjCType:"*" at:&note]; [c encodeValueOfObjCType:@encode(BOOL) at:&on]; }
- (id)initWithCoder:(NSCoder *)c { if (!(self = [super init])) return nil; NSInteger v = [c versionForClassName:@"Shape"]; name = [[c decodeObject] copy]; [c decodeValuesOfObjCTypes:"ff", &w, &h]; [c decodeArrayOfObjCType:@encode(int) count:4 at:pts]; [c decodeValueOfObjCType:@encode(NSRange) at:&r]; owner = [c decodeObject]; [c decodeValueOfObjCType:"*" at:&note]; [c decodeValueOfObjCType:@encode(BOOL) at:&on]; if (v != 2) printf("version %ld\n", (long)v); return self; }
- (NSString *)description { return [NSString stringWithFormat:@"%@(%.2f %.2f %d %d %@ <%@> %s %d)", name, w, h, pts[0], pts[3], NSStringFromRange(r), [owner name], note, on]; }
@end
@implementation Group
- (id)init { if ((self = [super init])) { kids = [NSMutableArray new]; big = -(1LL << 40); memcpy(raw, "ab\0cd", 5); } return self; } - (void)dealloc { [kids release]; [super dealloc]; } - (NSArray *)kids { return kids; } - (void)add:(Shape *)s { [kids addObject:s]; s.owner = self; }
- (void)encodeWithCoder:(NSCoder *)c { [super encodeWithCoder:c]; [c encodeObject:kids]; [c encodeValueOfObjCType:@encode(long long) at:&big]; [c encodeBytes:raw length:sizeof raw]; }
- (id)initWithCoder:(NSCoder *)c { if ((self = [super initWithCoder:c])) { [c decodeValueOfObjCType:@encode(id) at:&kids]; [c decodeValueOfObjCType:@encode(long long) at:&big]; NSUInteger n; const void *p = [c decodeBytesWithReturnedLength:&n]; memcpy(raw, p, MIN(n, sizeof raw)); if (n != 5 || memcmp(raw, "ab\0cd", 5)) printf("raw differs\n"); if ([c versionForClassName:@"Group"] != 5) printf("v?\n"); if (big != -1099511627776LL) printf("big?\n"); } return self; }
@end
int main(void) { NSAutoreleasePool *pool = [NSAutoreleasePool new]; Group *g = [Group shape:@"group"], *in = [Group shape:@"inner"]; Shape *s = [Shape shape:@"square"]; [g add:s]; [in add:[Shape shape:@"dot"]]; [g add:in]; [g add:s];
 NSData *d = [NSArchiver archivedDataWithRootObject:g]; printf("\n"); Group *b = [NSUnarchiver unarchiveObjectWithData:d]; printf("%s\n%s\n", [[b description] UTF8String], [[[b kids] description] UTF8String]); printf("%d %d %d\n", [[b kids] objectAtIndex:0] == [[b kids] objectAtIndex:2], [[[b kids] objectAtIndex:1] owner] == b, b == g);
 Shape *alone = [NSUnarchiver unarchiveObjectWithData:[NSArchiver archivedDataWithRootObject:s]]; printf("%s\n", [[alone description] UTF8String]);
 NSString *path = [NSTemporaryDirectory() stringByAppendingPathComponent:@"g.arc"]; printf("%d ", [NSArchiver archiveRootObject:[NSDictionary dictionaryWithObjectsAndKeys:[NSNumber numberWithInt:4], @"n", [NSDate dateWithTimeIntervalSinceReferenceDate:1.5], @"d", [NSSet setWithObject:@"x"], @"s", nil] toFile:path]); NSDictionary *e = [NSUnarchiver unarchiveObjectWithFile:path]; printf("%lu %d %.1f %s\n", (unsigned long)[e count], [[e objectForKey:@"n"] intValue], [[e objectForKey:@"d"] timeIntervalSinceReferenceDate], [[[e objectForKey:@"s"] anyObject] UTF8String]); [[NSFileManager defaultManager] removeItemAtPath:path error:NULL]; printf("%d\n", [NSUnarchiver unarchiveObjectWithFile:path] == nil);
 NSMutableData *m = [NSMutableData data]; NSArchiver *a = [[NSArchiver alloc] initForWritingWithMutableData:m]; int i = 42, back = 0; [a encodeRootObject:@"root"]; [a encodeValueOfObjCType:@encode(int) at:&i]; [a release]; NSUnarchiver *u = [[NSUnarchiver alloc] initForReadingWithData:m]; printf("%s %d ", [[u decodeObject] UTF8String], [u isAtEnd]); [u decodeValueOfObjCType:"i" at:&back]; printf("%d %d\n", back, [u isAtEnd]); [u release];
 @try { [NSUnarchiver unarchiveObjectWithData:[@"rubbish that is no archive" dataUsingEncoding:NSASCIIStringEncoding]]; printf("nothing\n"); } @catch (NSException *x) { printf("caught\n"); } [pool drain]; return 0; }
