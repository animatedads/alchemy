// classes of one's own where the library looks at what an object is
#import <Foundation/Foundation.h>
@interface Df : NSDateFormatter @end
@implementation Df - (void) dealloc { printf("df gone\n"); } @end
@interface Dc : NSDateComponents @end
@implementation Dc @end
@interface Um : NSUndoManager { int n; } @property (strong) NSString *s; @end
@implementation Um - (void) put: (NSNumber *) v { [[self prepareWithInvocationTarget: self] put: @(n)]; n = v.intValue; } - (int) n { return n; } @end
@interface Ka : NSKeyedArchiver @end
@implementation Ka @end
@interface Pt : NSObject <NSCoding> { int x; } @end
@implementation Pt - (id) init { self = [super init]; x = 7; return self; } - (void) encodeWithCoder: (NSCoder *) c { printf("keyed %d\n", [c allowsKeyedCoding]); [c encodeInt: x forKey: @"x"]; } - (id) initWithCoder: (NSCoder *) c { self = [super init]; x = [c decodeIntForKey: @"x"]; return self; } - (int) x { return x; } @end
int main(void) { @autoreleasepool {
  Df *f = [Df new]; [f setLocale: [NSLocale localeWithLocaleIdentifier: @"en_US_POSIX"]]; [f setTimeZone: [NSTimeZone timeZoneWithName: @"UTC"]]; [f setDateFormat: @"yyyy-MM-dd"]; [f setCalendar: [NSCalendar calendarWithIdentifier: NSCalendarIdentifierGregorian]]; printf("%s\n", [[f stringFromDate: [NSDate dateWithTimeIntervalSince1970: 86400]] UTF8String]);
  Dc *a = [Dc new]; NSDateComponents *b = [NSDateComponents new]; a.day = 3; b.day = 3; printf("%d\n", [b isEqual: a]);
  NSMutableData *d = [NSMutableData new]; Ka *k = [[Ka alloc] initForWritingWithMutableData: d]; [k encodeObject: [Pt new] forKey: @"p"]; [k finishEncoding];
  NSKeyedUnarchiver *r = [[NSKeyedUnarchiver alloc] initForReadingWithData: d]; printf("%d\n", [(Pt *)[r decodeObjectForKey: @"p"] x]); }
  printf("end\n"); return 0; }
