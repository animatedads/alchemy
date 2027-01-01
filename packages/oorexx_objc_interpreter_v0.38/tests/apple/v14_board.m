#import <Foundation/Foundation.h>
typedef NS_ENUM(NSInteger, JobState) { JobStateOpen, JobStateRunning, JobStateDone };
static NSString *const JobDidFinish = @"JobDidFinish";
@class Job;
@protocol JobDelegate <NSObject>
- (void)job:(Job *)job didMoveTo:(JobState)state;
@optional
- (BOOL)jobMayStart:(Job *)job;
@end
@interface Job : NSObject <NSSecureCoding, NSCopying>
@property (nonatomic, copy, readonly) NSString *name;
@property (nonatomic, readonly) NSDate *due;
@property (nonatomic, strong) NSMeasurement *length;
@property (nonatomic) JobState state;
@property (nonatomic, weak) id<JobDelegate> delegate;
- (instancetype)initWithName:(NSString *)name due:(NSDate *)due NS_DESIGNATED_INITIALIZER;
- (instancetype)init NS_UNAVAILABLE;
- (BOOL)start:(NSError **)error;
@end
@implementation Job
+ (BOOL)supportsSecureCoding { return YES; }
- (instancetype)initWithName:(NSString *)name due:(NSDate *)due { if ((self = [super init])) { _name = [name copy]; _due = due; } return self; }
- (instancetype)initWithCoder:(NSCoder *)c { self = [self initWithName:[c decodeObjectOfClass:[NSString class] forKey:@"name"] due:[c decodeObjectOfClass:[NSDate class] forKey:@"due"]]; _state = [c decodeIntegerForKey:@"state"]; return self; }
- (void)encodeWithCoder:(NSCoder *)c { [c encodeObject:_name forKey:@"name"]; [c encodeObject:_due forKey:@"due"]; [c encodeInteger:_state forKey:@"state"]; }
- (id)copyWithZone:(NSZone *)z { Job *j = [[[self class] allocWithZone:z] initWithName:_name due:_due]; j.state = _state; return j; }
- (BOOL)isEqual:(id)o { return [o isKindOfClass:[Job class]] && [_name isEqual:[o name]] && [_due isEqual:[o due]]; }
- (NSUInteger)hash { return _name.hash ^ _due.hash; }
- (void)setState:(JobState)s { if (s == _state) return; _state = s; [self.delegate job:self didMoveTo:s]; if (s == JobStateDone) [[NSNotificationCenter defaultCenter] postNotificationName:JobDidFinish object:self userInfo:@{@"name": self.name}]; }
- (BOOL)start:(NSError **)error {
  if ([self.delegate respondsToSelector:@selector(jobMayStart:)] && ![self.delegate jobMayStart:self]) { if (error) *error = [NSError errorWithDomain:@"Jobs" code:7 userInfo:@{NSLocalizedDescriptionKey: [NSString stringWithFormat:@"%@ may not start", _name]}]; return NO; }
  self.state = JobStateRunning; return YES; }
- (NSString *)description { static NSArray *w; if (!w) w = @[@"open", @"running", @"done"]; return [NSString stringWithFormat:@"%@[%@]", _name, w[_state]]; }
@end
@interface Board : NSObject <JobDelegate>
@property (nonatomic, readonly) NSMutableOrderedSet<Job *> *jobs;
@property (nonatomic, readonly) NSMutableArray<NSString *> *log;
@end
@implementation Board { id _token; NSCountedSet *_words; }
- (instancetype)init { if ((self = [super init])) { _jobs = [NSMutableOrderedSet new]; _log = [NSMutableArray new]; _words = [NSCountedSet new]; __weak typeof(self) me = self; _token = [[NSNotificationCenter defaultCenter] addObserverForName:JobDidFinish object:nil queue:nil usingBlock:^(NSNotification *n) { __strong typeof(me) s = me; [s.log addObject:[@"finished " stringByAppendingString:n.userInfo[@"name"]]]; }]; } return self; }
- (void)dealloc { [[NSNotificationCenter defaultCenter] removeObserver:_token]; printf("board gone\n"); }
- (void)add:(Job *)j { j.delegate = self; [_jobs addObject:j]; for (NSString *w in [j.name.lowercaseString componentsSeparatedByCharactersInSet:NSCharacterSet.whitespaceCharacterSet]) if (w.length) [_words addObject:w]; }
- (void)job:(Job *)job didMoveTo:(JobState)state { [_log addObject:[NSString stringWithFormat:@"%@ -> %ld", job.name, (long)state]]; }
- (BOOL)jobMayStart:(Job *)job { return ![job.name hasPrefix:@"Secret"]; }
- (NSUInteger)count:(NSString *)w { return [_words countForObject:w]; }
- (id)objectForKeyedSubscript:(NSString *)k { return [_jobs.array filteredArrayUsingPredicate:[NSPredicate predicateWithFormat:@"name CONTAINS[cd] %@", k]]; }
@end
int main(void) { @autoreleasepool {
  NSCalendar *cal = [[NSCalendar alloc] initWithCalendarIdentifier:NSCalendarIdentifierGregorian]; cal.timeZone = [NSTimeZone timeZoneWithName:@"Europe/London"];
  NSDateComponents *k = [NSDateComponents new]; k.year = 2026; k.month = 3; k.day = 28; k.hour = 12; NSDate *base = [cal dateFromComponents:k];
  Board *b = [Board new]; NSArray *names = @[@"Paint the fence", @"Mow the lawn", @"Secret plan", @"Café menu", @"paint boat"];
  [names enumerateObjectsUsingBlock:^(NSString *n, NSUInteger i, BOOL *stop) { NSDateComponents *d = [NSDateComponents new]; d.day = (NSInteger)((i * 3) % 5); [b add:[[Job alloc] initWithName:n due:[cal dateByAddingComponents:d toDate:base options:0]]]; }];
  [b add:[b.jobs.firstObject copy]]; printf("%lu jobs, %lu the, %lu paint\n", b.jobs.count, [b count:@"the"], [b count:@"paint"]);
  NSError *e = nil; for (Job *j in b.jobs) { if (![j start:&e]) printf("no: %s (%s %ld)\n", e.localizedDescription.UTF8String, e.domain.UTF8String, (long)e.code); else if (j.name.length > 11) j.state = JobStateDone; }
  printf("%s\n", [b.log componentsJoinedByString:@"; "].UTF8String); printf("%s\n", [[b[@"PAINT"] componentsJoinedByString:@","] UTF8String]); printf("%s\n", [[b[@"cafe"] firstObject] description].UTF8String);
  NSArray *s = [b.jobs sortedArrayUsingDescriptors:@[[NSSortDescriptor sortDescriptorWithKey:@"due" ascending:YES], [NSSortDescriptor sortDescriptorWithKey:@"name" ascending:YES selector:@selector(caseInsensitiveCompare:)]]];
  NSDateFormatter *f = [NSDateFormatter new]; f.locale = [NSLocale localeWithLocaleIdentifier:@"en_US_POSIX"]; f.timeZone = cal.timeZone; f.dateFormat = @"EEE d MMM HH:mm zzz"; for (Job *j in s) printf("%s: %s\n", j.name.UTF8String, [f stringFromDate:j.due].UTF8String);
  NSData *d = [NSKeyedArchiver archivedDataWithRootObject:s requiringSecureCoding:YES error:&e]; NSArray *r = [NSKeyedUnarchiver unarchivedObjectOfClasses:[NSSet setWithObjects:[NSArray class], [Job class], nil] fromData:d error:&e]; printf("%d %s\n", [r isEqual:s], [[r valueForKeyPath:@"@unionOfObjects.state"] componentsJoinedByString:@" "].UTF8String);
  NSMutableDictionary<NSNumber *, NSMutableArray *> *g = [NSMutableDictionary new]; for (Job *j in s) { if (!g[@(j.state)]) g[@(j.state)] = [NSMutableArray new]; [g[@(j.state)] addObject:j.name]; }
  for (NSNumber *n in [g.allKeys sortedArrayUsingSelector:@selector(compare:)]) printf("%d: %s\n", n.intValue, [[g[n] componentsJoinedByString:@" | "] UTF8String]);
  NSDictionary *js = @{@"jobs": [s valueForKey:@"name"], @"n": @(s.count), @"ok": @YES, @"none": [NSNull null], @"pi": @3.25}; NSData *jd = [NSJSONSerialization dataWithJSONObject:js options:NSJSONWritingSortedKeys error:NULL]; printf("%s\n", [[NSString alloc] initWithData:jd encoding:NSUTF8StringEncoding].UTF8String); printf("%d\n", [[NSJSONSerialization JSONObjectWithData:jd options:0 error:NULL] isEqual:js]);
  } printf("end\n"); return 0; }
