// classes of one's own where GNUstep is otherwise: it forgets to let two of them go, its defaults are closed in the judge's sandbox, its parser does not start, it groups 12,345.5 as 12,346
#import <Foundation/Foundation.h>
#import <objc/runtime.h>
static void P(id x) { printf("%s\n", x ? [[x description] UTF8String] : "(nil)"); }
@interface D : NSObject <NSCoding, NSXMLParserDelegate> @property (nonatomic, copy) NSString *v; @property (nonatomic) int k; - (void)got:(NSNotification *)x; @end
@implementation D - (void)got:(NSNotification *)x { printf("got %s ", [[x name] UTF8String]); }
- (void)encodeWithCoder:(NSCoder *)c { [c encodeObject:self.v forKey:@"v"]; [c encodeInteger:self.k forKey:@"k"]; } - (id)initWithCoder:(NSCoder *)c { if ((self = [super init])) { self.v = [c decodeObjectForKey:@"v"]; self.k = (int)[c decodeIntegerForKey:@"k"]; } return self; }
- (void)parser:(NSXMLParser *)p didStartElement:(NSString *)e namespaceURI:(NSString *)u qualifiedName:(NSString *)q attributes:(NSDictionary *)a { printf("<%s %d> ", [e UTF8String], [p isKindOfClass:[NSObject class]]); } @end
@interface OwnDate : NSDate @property (nonatomic) int n; @property (nonatomic, copy) NSString *tag; - (int)twice; @end
@implementation OwnDate - (NSTimeInterval)timeIntervalSinceReferenceDate { self.n++; printf("<%s> ", sel_getName(_cmd)); return 100; }
- (int)twice { return self.n * 2; } - (void)dealloc { printf("dealloc %s\n", [self.tag UTF8String]); } @end
static void testDate(void) { @autoreleasepool { NSMutableData *m = [NSMutableData data]; OwnDate *o = [[OwnDate alloc] init]; o.tag = @"T"; printf("%.0f %d ", [o timeIntervalSinceReferenceDate], [o isEqualToDate:[NSDate dateWithTimeIntervalSinceReferenceDate:100]]); printf("%.0f\n", [o timeIntervalSince1970]);
  printf("%d %s %d %d\n", [o twice], [NSStringFromClass([o class]) UTF8String], [o isKindOfClass:[NSDate class]], [o isMemberOfClass:[OwnDate class]]); } }
@interface OwnNumberFormatter : NSNumberFormatter @property (nonatomic) int n; @property (nonatomic, copy) NSString *tag; - (int)twice; @end
@implementation OwnNumberFormatter - (instancetype)init { if ((self = [super init])) { self.locale = [NSLocale localeWithLocaleIdentifier:@"en_US"]; self.numberStyle = NSNumberFormatterDecimalStyle; } return self; }
- (NSString *)stringFromNumber:(NSNumber *)d { self.n++; printf("<%s> ", sel_getName(_cmd)); return [@"#" stringByAppendingString:[super stringFromNumber:d]]; }
- (int)twice { return self.n * 2; } - (void)dealloc { printf("dealloc %s\n", [self.tag UTF8String]); } @end
static void testNumberFormatter(void) { @autoreleasepool { NSMutableData *m = [NSMutableData data]; OwnNumberFormatter *o = [[OwnNumberFormatter alloc] init]; o.tag = @"T"; P([o stringFromNumber:@12345.5]); P([o numberFromString:@"1,234"]);
  printf("%d %s %d %d\n", [o twice], [NSStringFromClass([o class]) UTF8String], [o isKindOfClass:[NSNumberFormatter class]], [o isMemberOfClass:[OwnNumberFormatter class]]); } }
@interface OwnOperationQueue : NSOperationQueue @property (nonatomic) int n; @property (nonatomic, copy) NSString *tag; - (int)twice; @end
@implementation OwnOperationQueue - (void)addOperation:(NSOperation *)x { self.n++; printf("<%s> ", sel_getName(_cmd)); [super addOperation:x]; }
- (int)twice { return self.n * 2; } - (void)dealloc { printf("dealloc %s\n", [self.tag UTF8String]); } @end
static void testOperationQueue(void) { @autoreleasepool { NSMutableData *m = [NSMutableData data]; OwnOperationQueue *o = [[OwnOperationQueue alloc] init]; o.tag = @"T"; [o setMaxConcurrentOperationCount:1]; [o addOperation:[NSBlockOperation blockOperationWithBlock:^{ printf("ran "); }]]; [o waitUntilAllOperationsAreFinished]; printf("%lu\n", (unsigned long)o.operationCount);
  printf("%d %s %d %d\n", [o twice], [NSStringFromClass([o class]) UTF8String], [o isKindOfClass:[NSOperationQueue class]], [o isMemberOfClass:[OwnOperationQueue class]]); } }
@interface OwnUndoManager : NSUndoManager @property (nonatomic) int n; @property (nonatomic, copy) NSString *tag; - (int)twice; @end
@implementation OwnUndoManager - (void)undo { self.n++; printf("<%s> ", sel_getName(_cmd)); [super undo]; }
- (int)twice { return self.n * 2; } - (void)dealloc { printf("dealloc %s\n", [self.tag UTF8String]); } @end
static void testUndoManager(void) { @autoreleasepool { NSMutableData *m = [NSMutableData data]; OwnUndoManager *o = [[OwnUndoManager alloc] init]; o.tag = @"T"; D *d = [D new]; d.v = @"new"; [o registerUndoWithTarget:d selector:@selector(setV:) object:@"old"]; printf("%d ", [o canUndo]); [o undo]; P(d.v); printf("%d %d\n", [o canUndo], [o canRedo]);
  printf("%d %s %d %d\n", [o twice], [NSStringFromClass([o class]) UTF8String], [o isKindOfClass:[NSUndoManager class]], [o isMemberOfClass:[OwnUndoManager class]]); } }
@interface OwnUserDefaults : NSUserDefaults @property (nonatomic) int n; @property (nonatomic, copy) NSString *tag; - (int)twice; @end
@implementation OwnUserDefaults - (id)objectForKey:(NSString *)k { self.n++; printf("<%s> ", sel_getName(_cmd)); return [super objectForKey:k]; }
- (int)twice { return self.n * 2; } - (void)dealloc { printf("dealloc %s\n", [self.tag UTF8String]); } @end
static void testUserDefaults(void) { @autoreleasepool { NSMutableData *m = [NSMutableData data]; OwnUserDefaults *o = [[OwnUserDefaults alloc] init]; o.tag = @"T"; [o setObject:@"1" forKey:@"zz"]; P([o objectForKey:@"zz"]); [o removeObjectForKey:@"zz"]; P([o objectForKey:@"zz"]);
  printf("%d %s %d %d\n", [o twice], [NSStringFromClass([o class]) UTF8String], [o isKindOfClass:[NSUserDefaults class]], [o isMemberOfClass:[OwnUserDefaults class]]); } }
@interface OwnXMLParser : NSXMLParser @property (nonatomic) int n; @property (nonatomic, copy) NSString *tag; - (int)twice; @end
@implementation OwnXMLParser - (BOOL)parse { self.n++; printf("<%s> ", sel_getName(_cmd)); return [super parse]; }
- (int)twice { return self.n * 2; } - (void)dealloc { printf("dealloc %s\n", [self.tag UTF8String]); } @end
static void testXMLParser(void) { @autoreleasepool { NSMutableData *m = [NSMutableData data]; OwnXMLParser *o = [[OwnXMLParser alloc] initWithData:[@"<a><b>x</b></a>" dataUsingEncoding:NSUTF8StringEncoding]]; o.tag = @"T"; D *d = [D new]; o.delegate = d; o.tag = @"t"; printf("%d %ld\n", [o parse], (long)[o lineNumber]);
  printf("%d %s %d %d\n", [o twice], [NSStringFromClass([o class]) UTF8String], [o isKindOfClass:[NSXMLParser class]], [o isMemberOfClass:[OwnXMLParser class]]); } }
int main(void) { printf("-- NSDate\n"); testDate(); printf("-- NSNumberFormatter\n"); testNumberFormatter(); printf("-- NSOperationQueue\n"); testOperationQueue(); printf("-- NSUndoManager\n"); testUndoManager(); printf("-- NSUserDefaults\n"); testUserDefaults(); printf("-- NSXMLParser\n"); testXMLParser(); return 0; }
