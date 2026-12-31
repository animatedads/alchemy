#import <Foundation/Foundation.h>
/* keep a model: archive, property list, JSON, a file, KVC, undo */
@interface Task : NSObject <NSSecureCoding>
@property (nonatomic, copy) NSString *title; @property (nonatomic) BOOL done; @property (nonatomic) NSInteger rank; @property (nonatomic, strong) NSDate *due; @property (nonatomic, strong) NSMutableArray<Task *> *parts;
@end
@implementation Task
+ (BOOL)supportsSecureCoding { return YES; }
- (instancetype)init { if ((self = [super init])) { _parts = [NSMutableArray new]; _title = @"untitled"; } return self; }
- (instancetype)initWithCoder:(NSCoder *)c {
  if ((self = [super init])) {
    _title = [c decodeObjectOfClass:[NSString class] forKey:@"title"]; _done = [c decodeBoolForKey:@"done"]; _rank = [c decodeIntegerForKey:@"rank"]; _due = [c decodeObjectOfClass:NSDate.class forKey:@"due"];
    _parts = [[c decodeObjectOfClasses:[NSSet setWithObjects:NSArray.class, Task.class, nil] forKey:@"parts"] mutableCopy];
  } return self;
}
- (void)encodeWithCoder:(NSCoder *)c { [c encodeObject:_title forKey:@"title"]; [c encodeBool:_done forKey:@"done"]; [c encodeInteger:_rank forKey:@"rank"]; [c encodeObject:_due forKey:@"due"]; [c encodeObject:_parts forKey:@"parts"]; }
- (NSDictionary *)asDictionary {
  NSMutableDictionary *d = [[self dictionaryWithValuesForKeys:@[@"title", @"done", @"rank"]] mutableCopy];
  if (_due) d[@"due"] = @(_due.timeIntervalSince1970);
  if (_parts.count) d[@"parts"] = [_parts valueForKey:@"asDictionary"];
  return d;
}
- (void)setValue:(id)v forUndefinedKey:(NSString *)k { printf("no key %s\n", k.UTF8String); }
- (void)setNilValueForKey:(NSString *)k { if ([k isEqual:@"rank"]) self.rank = -1; else [super setNilValueForKey:k]; }
@end
@interface Editor : NSObject @property (strong) NSUndoManager *undo; @property (strong) Task *task; @end
@implementation Editor
- (void)rename:(NSString *)t { [[self.undo prepareWithInvocationTarget:self] rename:self.task.title]; if (!self.undo.isUndoing) [self.undo setActionName:@"Rename"]; self.task.title = t; }
- (void)observeValueForKeyPath:(NSString *)p ofObject:(id)o change:(NSDictionary<NSKeyValueChangeKey, id> *)ch context:(void *)x { printf("%s: %s -> %s\n", p.UTF8String, [ch[NSKeyValueChangeOldKey] description].UTF8String, [ch[NSKeyValueChangeNewKey] description].UTF8String); }
@end
int main(void) {
  @autoreleasepool {
    Task *t = [Task new]; t.title = @"Move house"; t.due = [NSDate dateWithTimeIntervalSince1970:86400 * 365.0];
    for (NSString *s in @[@"pack", @"van"]) { Task *p = [Task new]; p.title = s; p.done = [s isEqual:@"pack"]; [t.parts addObject:p]; }
    NSError *e = nil;
    NSData *d = [NSKeyedArchiver archivedDataWithRootObject:t requiringSecureCoding:YES error:&e];
    Task *u = [NSKeyedUnarchiver unarchivedObjectOfClass:Task.class fromData:d error:&e];
    printf("%s %d %lu %s %d\n", u.title.UTF8String, u != t, (unsigned long)u.parts.count, u.parts[1].title.UTF8String, u.parts[0].done);
    NSData *j = [NSJSONSerialization dataWithJSONObject:[t asDictionary] options:NSJSONWritingSortedKeys | NSJSONWritingPrettyPrinted error:&e];
    printf("%s\n", [[NSString alloc] initWithData:j encoding:NSUTF8StringEncoding].UTF8String);
    NSDictionary *back = [NSJSONSerialization JSONObjectWithData:j options:0 error:&e];
    printf("%d %s\n", [back isEqual:[t asDictionary]], [back valueForKeyPath:@"parts.title"] ? [[back valueForKeyPath:@"parts.title"] componentsJoinedByString:@"+"].UTF8String : "none");
    if (![NSJSONSerialization JSONObjectWithData:[@"{\"a\": [1, 2,, 3]}" dataUsingEncoding:NSUTF8StringEncoding] options:0 error:&e]) printf("bad json: %s %ld\n", e.domain.UTF8String, (long)e.code);
    NSString *path = [NSTemporaryDirectory() stringByAppendingPathComponent:@"task.plist"];
    NSData *pl = [NSPropertyListSerialization dataWithPropertyList:[t asDictionary] format:NSPropertyListXMLFormat_v1_0 options:0 error:&e];
    printf("%d %d\n", [pl writeToFile:path options:NSDataWritingAtomic error:&e], [NSFileManager.defaultManager fileExistsAtPath:path]);
    NSDictionary *r = [NSDictionary dictionaryWithContentsOfFile:path]; printf("%s %s\n", [r[@"rank"] description].UTF8String, [[r[@"parts"] lastObject][@"title"] UTF8String]);
    [t setValuesForKeysWithDictionary:@{@"title": @"Moved", @"rank": @3, @"colour": @"red"}]; [t setValue:nil forKey:@"rank"]; printf("%s %ld\n", t.title.UTF8String, (long)t.rank);
    @try { [t setValue:nil forKey:@"done"]; } @catch (NSException *x) { printf("%s\n", x.name.UTF8String); }
    @try { [t valueForKey:@"size"]; } @catch (NSException *x) { printf("%s\n", x.name.UTF8String); }
    Editor *ed = [Editor new]; ed.undo = [NSUndoManager new]; ed.undo.groupsByEvent = NO; ed.task = t;
    [t addObserver:ed forKeyPath:@"title" options:NSKeyValueObservingOptionNew | NSKeyValueObservingOptionOld context:NULL];
    for (NSString *s in @[@"One", @"Two"]) { [ed.undo beginUndoGrouping]; [ed rename:s]; [ed.undo endUndoGrouping]; }
    printf("%s\n", ed.undo.undoActionName.UTF8String); [ed.undo undo]; [ed.undo undo]; printf("%d %d\n", ed.undo.canUndo, ed.undo.canRedo); [ed.undo redo];
    [t removeObserver:ed forKeyPath:@"title"]; printf("%s\n", t.title.UTF8String);
  }
  return 0;
}
