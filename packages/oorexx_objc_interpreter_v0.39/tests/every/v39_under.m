// classes of one's own under 22 of Foundation's classes: a property, an override that asks super, a method of its own
#import <Foundation/Foundation.h>
#import <objc/runtime.h>
static void P(id x) { printf("%s\n", x ? [[x description] UTF8String] : "(nil)"); }
@interface D : NSObject <NSCoding, NSXMLParserDelegate> @property (nonatomic, copy) NSString *v; @property (nonatomic) int k; - (void)got:(NSNotification *)x; @end
@implementation D - (void)got:(NSNotification *)x { printf("got %s ", [[x name] UTF8String]); }
- (void)encodeWithCoder:(NSCoder *)c { [c encodeObject:self.v forKey:@"v"]; [c encodeInteger:self.k forKey:@"k"]; } - (id)initWithCoder:(NSCoder *)c { if ((self = [super init])) { self.v = [c decodeObjectForKey:@"v"]; self.k = (int)[c decodeIntegerForKey:@"k"]; } return self; }
- (void)parser:(NSXMLParser *)p didStartElement:(NSString *)e namespaceURI:(NSString *)u qualifiedName:(NSString *)q attributes:(NSDictionary *)a { printf("<%s %d> ", [e UTF8String], [p isKindOfClass:[NSObject class]]); } @end
@interface OwnByteCountFormatter : NSByteCountFormatter @property (nonatomic) int n; @property (nonatomic, copy) NSString *tag; - (int)twice; @end
@implementation OwnByteCountFormatter - (NSString *)stringFromByteCount:(long long)b { self.n++; printf("<%s> ", sel_getName(_cmd)); return [super stringFromByteCount:b]; }
- (int)twice { return self.n * 2; } - (void)dealloc { printf("dealloc %s\n", [self.tag UTF8String]); } @end
static void testByteCountFormatter(void) { @autoreleasepool { NSMutableData *m = [NSMutableData data]; OwnByteCountFormatter *o = [[OwnByteCountFormatter alloc] init]; o.tag = @"T"; P([o stringFromByteCount:0] ? @"ok" : nil);
  printf("%d %s %d %d\n", [o twice], [NSStringFromClass([o class]) UTF8String], [o isKindOfClass:[NSByteCountFormatter class]], [o isMemberOfClass:[OwnByteCountFormatter class]]); } }
@interface OwnCache : NSCache @property (nonatomic) int n; @property (nonatomic, copy) NSString *tag; - (int)twice; @end
@implementation OwnCache - (id)objectForKey:(id)k { self.n++; printf("<%s> ", sel_getName(_cmd)); id v = [super objectForKey:k]; return v ?: @"made"; }
- (void)setObject:(id)v forKey:(id)k { self.n++; printf("<%s> ", sel_getName(_cmd)); [super setObject:v forKey:k]; }
- (int)twice { return self.n * 2; } - (void)dealloc { printf("dealloc %s\n", [self.tag UTF8String]); } @end
static void testCache(void) { @autoreleasepool { NSMutableData *m = [NSMutableData data]; OwnCache *o = [[OwnCache alloc] init]; o.tag = @"T"; [o setObject:@"1" forKey:@"a"]; P([o objectForKey:@"a"]); P([o objectForKey:@"b"]); [o setCountLimit:5]; printf("%lu\n", (unsigned long)[o countLimit]); [o removeAllObjects]; P([o objectForKey:@"a"]);
  printf("%d %s %d %d\n", [o twice], [NSStringFromClass([o class]) UTF8String], [o isKindOfClass:[NSCache class]], [o isMemberOfClass:[OwnCache class]]); } }
@interface OwnCoder : NSCoder @property (nonatomic) int n; @property (nonatomic, copy) NSString *tag; - (int)twice; @end
@implementation OwnCoder - (BOOL)allowsKeyedCoding { return YES; }
- (void)encodeObject:(id)x forKey:(NSString *)k { printf("[%s=%s] ", [k UTF8String], [[x description] UTF8String]); }
- (void)encodeInt:(int)x forKey:(NSString *)k { printf("[%s=%d] ", [k UTF8String], x); }
- (void)encodeInteger:(NSInteger)x forKey:(NSString *)k { printf("[%s=%ld] ", [k UTF8String], (long)x); }
- (id)decodeObjectForKey:(NSString *)k { return [k uppercaseString]; }
- (NSInteger)decodeIntegerForKey:(NSString *)k { return 7; }
- (int)twice { return self.n * 2; } - (void)dealloc { printf("dealloc %s\n", [self.tag UTF8String]); } @end
static void testCoder(void) { @autoreleasepool { NSMutableData *m = [NSMutableData data]; OwnCoder *o = [[OwnCoder alloc] init]; o.tag = @"T"; D *d = [D new]; d.v = @"val"; [d encodeWithCoder:o]; d = [[D alloc] initWithCoder:o]; P(d.v); printf("%d\n", d.k);
  printf("%d %s %d %d\n", [o twice], [NSStringFromClass([o class]) UTF8String], [o isKindOfClass:[NSCoder class]], [o isMemberOfClass:[OwnCoder class]]); } }
@interface OwnCondition : NSCondition @property (nonatomic) int n; @property (nonatomic, copy) NSString *tag; - (int)twice; @end
@implementation OwnCondition - (void)lock { self.n++; printf("<%s> ", sel_getName(_cmd)); [super lock]; }
- (void)unlock { self.n++; printf("<%s> ", sel_getName(_cmd)); [super unlock]; }
- (int)twice { return self.n * 2; } - (void)dealloc { printf("dealloc %s\n", [self.tag UTF8String]); } @end
static void testCondition(void) { @autoreleasepool { NSMutableData *m = [NSMutableData data]; OwnCondition *o = [[OwnCondition alloc] init]; o.tag = @"T"; o.name = @"q"; [o lock]; [o unlock]; P(o.name);
  printf("%d %s %d %d\n", [o twice], [NSStringFromClass([o class]) UTF8String], [o isKindOfClass:[NSCondition class]], [o isMemberOfClass:[OwnCondition class]]); } }
@interface OwnConditionLock : NSConditionLock @property (nonatomic) int n; @property (nonatomic, copy) NSString *tag; - (int)twice; @end
@implementation OwnConditionLock - (void)unlockWithCondition:(NSInteger)c { self.n++; printf("<%s> ", sel_getName(_cmd)); [super unlockWithCondition:c]; }
- (int)twice { return self.n * 2; } - (void)dealloc { printf("dealloc %s\n", [self.tag UTF8String]); } @end
static void testConditionLock(void) { @autoreleasepool { NSMutableData *m = [NSMutableData data]; OwnConditionLock *o = [[OwnConditionLock alloc] initWithCondition:1]; o.tag = @"T"; [o lock]; [o unlockWithCondition:3]; printf("%ld\n", (long)o.condition);
  printf("%d %s %d %d\n", [o twice], [NSStringFromClass([o class]) UTF8String], [o isKindOfClass:[NSConditionLock class]], [o isMemberOfClass:[OwnConditionLock class]]); } }
@interface OwnDateComponents : NSDateComponents @property (nonatomic) int n; @property (nonatomic, copy) NSString *tag; - (int)twice; @end
@implementation OwnDateComponents - (NSInteger)year { self.n++; printf("<%s> ", sel_getName(_cmd)); return [super year]; }
- (int)twice { return self.n * 2; } - (void)dealloc { printf("dealloc %s\n", [self.tag UTF8String]); } @end
static void testDateComponents(void) { @autoreleasepool { NSMutableData *m = [NSMutableData data]; OwnDateComponents *o = [[OwnDateComponents alloc] init]; o.tag = @"T"; o.year = 2020; o.month = 2; o.day = 3; printf("%ld %ld\n", (long)o.year, (long)o.month);
  printf("%d %s %d %d\n", [o twice], [NSStringFromClass([o class]) UTF8String], [o isKindOfClass:[NSDateComponents class]], [o isMemberOfClass:[OwnDateComponents class]]); } }
@interface OwnDateFormatter : NSDateFormatter @property (nonatomic) int n; @property (nonatomic, copy) NSString *tag; - (int)twice; @end
@implementation OwnDateFormatter - (instancetype)init { if ((self = [super init])) { self.locale = [NSLocale localeWithLocaleIdentifier:@"en_US_POSIX"]; self.timeZone = [NSTimeZone timeZoneForSecondsFromGMT:0]; self.dateFormat = @"yyyy-MM-dd HH:mm"; } return self; }
- (NSString *)stringFromDate:(NSDate *)d { self.n++; printf("<%s> ", sel_getName(_cmd)); return [[super stringFromDate:d] stringByAppendingString:@"Z"]; }
- (int)twice { return self.n * 2; } - (void)dealloc { printf("dealloc %s\n", [self.tag UTF8String]); } @end
static void testDateFormatter(void) { @autoreleasepool { NSMutableData *m = [NSMutableData data]; OwnDateFormatter *o = [[OwnDateFormatter alloc] init]; o.tag = @"T"; P([o stringFromDate:[NSDate dateWithTimeIntervalSince1970:86400]]); P([o dateFormat]); printf("%.0f\n", [[o dateFromString:@"1970-01-03 00:00"] timeIntervalSince1970]);
  printf("%d %s %d %d\n", [o twice], [NSStringFromClass([o class]) UTF8String], [o isKindOfClass:[NSDateFormatter class]], [o isMemberOfClass:[OwnDateFormatter class]]); } }
@interface OwnFileManager : NSFileManager @property (nonatomic) int n; @property (nonatomic, copy) NSString *tag; - (int)twice; @end
@implementation OwnFileManager - (BOOL)fileExistsAtPath:(NSString *)p { self.n++; printf("<%s> ", sel_getName(_cmd)); return [super fileExistsAtPath:p]; }
- (int)twice { return self.n * 2; } - (void)dealloc { printf("dealloc %s\n", [self.tag UTF8String]); } @end
static void testFileManager(void) { @autoreleasepool { NSMutableData *m = [NSMutableData data]; OwnFileManager *o = [[OwnFileManager alloc] init]; o.tag = @"T"; printf("%d %d\n", [o fileExistsAtPath:@"/nope"], [o createFileAtPath:@"/tmp/v39f" contents:nil attributes:nil]); [o removeItemAtPath:@"/tmp/v39f" error:NULL];
  printf("%d %s %d %d\n", [o twice], [NSStringFromClass([o class]) UTF8String], [o isKindOfClass:[NSFileManager class]], [o isMemberOfClass:[OwnFileManager class]]); } }
@interface OwnHTTPURLResponse : NSHTTPURLResponse @property (nonatomic) int n; @property (nonatomic, copy) NSString *tag; - (int)twice; @end
@implementation OwnHTTPURLResponse - (NSInteger)statusCode { self.n++; printf("<%s> ", sel_getName(_cmd)); return [super statusCode] + 1; }
- (int)twice { return self.n * 2; } - (void)dealloc { printf("dealloc %s\n", [self.tag UTF8String]); } @end
static void testHTTPURLResponse(void) { @autoreleasepool { NSMutableData *m = [NSMutableData data]; OwnHTTPURLResponse *o = [[OwnHTTPURLResponse alloc] initWithURL:[NSURL URLWithString:@"http://a.b/c"] statusCode:200 HTTPVersion:@"HTTP/1.1" headerFields:@{@"A": @"b"}]; o.tag = @"T"; printf("%ld\n", (long)[o statusCode]); P([[o URL] absoluteString]); P([o allHeaderFields][@"A"]);
  printf("%d %s %d %d\n", [o twice], [NSStringFromClass([o class]) UTF8String], [o isKindOfClass:[NSHTTPURLResponse class]], [o isMemberOfClass:[OwnHTTPURLResponse class]]); } }
@interface OwnLock : NSLock @property (nonatomic) int n; @property (nonatomic, copy) NSString *tag; - (int)twice; @end
@implementation OwnLock - (void)lock { self.n++; printf("<%s> ", sel_getName(_cmd)); [super lock]; }
- (void)unlock { self.n++; printf("<%s> ", sel_getName(_cmd)); [super unlock]; }
- (int)twice { return self.n * 2; } - (void)dealloc { printf("dealloc %s\n", [self.tag UTF8String]); } @end
static void testLock(void) { @autoreleasepool { NSMutableData *m = [NSMutableData data]; OwnLock *o = [[OwnLock alloc] init]; o.tag = @"T"; o.name = @"q"; [o lock]; [o unlock]; P(o.name);
  printf("%d %s %d %d\n", [o twice], [NSStringFromClass([o class]) UTF8String], [o isKindOfClass:[NSLock class]], [o isMemberOfClass:[OwnLock class]]); } }
@interface OwnMutableURLRequest : NSMutableURLRequest @property (nonatomic) int n; @property (nonatomic, copy) NSString *tag; - (int)twice; @end
@implementation OwnMutableURLRequest - (void)setHTTPMethod:(NSString *)m { self.n++; printf("<%s> ", sel_getName(_cmd)); [super setHTTPMethod:[m uppercaseString]]; }
- (int)twice { return self.n * 2; } - (void)dealloc { printf("dealloc %s\n", [self.tag UTF8String]); } @end
static void testMutableURLRequest(void) { @autoreleasepool { NSMutableData *m = [NSMutableData data]; OwnMutableURLRequest *o = [[OwnMutableURLRequest alloc] initWithURL:[NSURL URLWithString:@"http://a.b/c"]]; o.tag = @"T"; [o setHTTPMethod:@"post"]; P([o HTTPMethod]); P([[o URL] absoluteString]); [o setValue:@"1" forHTTPHeaderField:@"X"]; P([o valueForHTTPHeaderField:@"X"]);
  printf("%d %s %d %d\n", [o twice], [NSStringFromClass([o class]) UTF8String], [o isKindOfClass:[NSMutableURLRequest class]], [o isMemberOfClass:[OwnMutableURLRequest class]]); } }
@interface OwnNotificationCenter : NSNotificationCenter @property (nonatomic) int n; @property (nonatomic, copy) NSString *tag; - (int)twice; @end
@implementation OwnNotificationCenter - (void)postNotificationName:(NSString *)a object:(id)b userInfo:(NSDictionary *)i { self.n++; printf("<%s> ", sel_getName(_cmd)); [super postNotificationName:a object:b userInfo:i]; }
- (int)twice { return self.n * 2; } - (void)dealloc { printf("dealloc %s\n", [self.tag UTF8String]); } @end
static void testNotificationCenter(void) { @autoreleasepool { NSMutableData *m = [NSMutableData data]; OwnNotificationCenter *o = [[OwnNotificationCenter alloc] init]; o.tag = @"T"; D *d = [D new]; [o addObserver:d selector:@selector(got:) name:@"N" object:nil]; [o postNotificationName:@"N" object:@"x" userInfo:@{@"k": @1}]; [o removeObserver:d]; [o postNotificationName:@"N" object:@"x" userInfo:nil]; printf("\n");
  printf("%d %s %d %d\n", [o twice], [NSStringFromClass([o class]) UTF8String], [o isKindOfClass:[NSNotificationCenter class]], [o isMemberOfClass:[OwnNotificationCenter class]]); } }
@interface OwnProcessInfo : NSProcessInfo @property (nonatomic) int n; @property (nonatomic, copy) NSString *tag; - (int)twice; @end
@implementation OwnProcessInfo - (NSString *)processName { self.n++; printf("<%s> ", sel_getName(_cmd)); return @"mine"; }
- (int)twice { return self.n * 2; } - (void)dealloc { printf("dealloc %s\n", [self.tag UTF8String]); } @end
static void testProcessInfo(void) { @autoreleasepool { NSMutableData *m = [NSMutableData data]; OwnProcessInfo *o = [[OwnProcessInfo alloc] init]; o.tag = @"T"; P([o processName]);
  printf("%d %s %d %d\n", [o twice], [NSStringFromClass([o class]) UTF8String], [o isKindOfClass:[NSProcessInfo class]], [o isMemberOfClass:[OwnProcessInfo class]]); } }
@interface OwnProgress : NSProgress @property (nonatomic) int n; @property (nonatomic, copy) NSString *tag; - (int)twice; @end
@implementation OwnProgress - (void)setCompletedUnitCount:(int64_t)v { self.n++; printf("<%s> ", sel_getName(_cmd)); [super setCompletedUnitCount:v]; }
- (int)twice { return self.n * 2; } - (void)dealloc { printf("dealloc %s\n", [self.tag UTF8String]); } @end
static void testProgress(void) { @autoreleasepool { NSMutableData *m = [NSMutableData data]; OwnProgress *o = [[OwnProgress alloc] init]; o.tag = @"T"; o.totalUnitCount = 4; o.completedUnitCount = 1; printf("%.2f\n", o.fractionCompleted);
  printf("%d %s %d %d\n", [o twice], [NSStringFromClass([o class]) UTF8String], [o isKindOfClass:[NSProgress class]], [o isMemberOfClass:[OwnProgress class]]); } }
@interface OwnRecursiveLock : NSRecursiveLock @property (nonatomic) int n; @property (nonatomic, copy) NSString *tag; - (int)twice; @end
@implementation OwnRecursiveLock - (void)lock { self.n++; printf("<%s> ", sel_getName(_cmd)); [super lock]; }
- (void)unlock { self.n++; printf("<%s> ", sel_getName(_cmd)); [super unlock]; }
- (int)twice { return self.n * 2; } - (void)dealloc { printf("dealloc %s\n", [self.tag UTF8String]); } @end
static void testRecursiveLock(void) { @autoreleasepool { NSMutableData *m = [NSMutableData data]; OwnRecursiveLock *o = [[OwnRecursiveLock alloc] init]; o.tag = @"T"; o.name = @"q"; [o lock]; [o unlock]; P(o.name);
  printf("%d %s %d %d\n", [o twice], [NSStringFromClass([o class]) UTF8String], [o isKindOfClass:[NSRecursiveLock class]], [o isMemberOfClass:[OwnRecursiveLock class]]); } }
@interface OwnScanner : NSScanner @property (nonatomic) int n; @property (nonatomic, copy) NSString *tag; - (int)twice; @end
@implementation OwnScanner - (BOOL)scanInt:(int *)v { self.n++; printf("<%s> ", sel_getName(_cmd)); return [super scanInt:v]; }
- (int)twice { return self.n * 2; } - (void)dealloc { printf("dealloc %s\n", [self.tag UTF8String]); } @end
static void testScanner(void) { @autoreleasepool { NSMutableData *m = [NSMutableData data]; OwnScanner *o = [[OwnScanner alloc] initWithString:@" 42 x"]; o.tag = @"T"; int v = 0; printf("%d ", [o scanInt:&v]); printf("%d %d\n", v, [o isAtEnd]);
  printf("%d %s %d %d\n", [o twice], [NSStringFromClass([o class]) UTF8String], [o isKindOfClass:[NSScanner class]], [o isMemberOfClass:[OwnScanner class]]); } }
@interface OwnURL : NSURL @property (nonatomic) int n; @property (nonatomic, copy) NSString *tag; - (int)twice; @end
@implementation OwnURL - (NSString *)host { self.n++; printf("<%s> ", sel_getName(_cmd)); return [super host]; }
- (int)twice { return self.n * 2; } - (void)dealloc { printf("dealloc %s\n", [self.tag UTF8String]); } @end
static void testURL(void) { @autoreleasepool { NSMutableData *m = [NSMutableData data]; OwnURL *o = [[OwnURL alloc] initWithString:@"http://a.b/c/d"]; o.tag = @"T"; P([o host]); P([o absoluteString]); P([o path]); P([o lastPathComponent]);
  printf("%d %s %d %d\n", [o twice], [NSStringFromClass([o class]) UTF8String], [o isKindOfClass:[NSURL class]], [o isMemberOfClass:[OwnURL class]]); } }
@interface OwnURLCache : NSURLCache @property (nonatomic) int n; @property (nonatomic, copy) NSString *tag; - (int)twice; @end
@implementation OwnURLCache - (NSCachedURLResponse *)cachedResponseForRequest:(NSURLRequest *)r { self.n++; printf("<%s> ", sel_getName(_cmd)); return nil; }
- (int)twice { return self.n * 2; } - (void)dealloc { printf("dealloc %s\n", [self.tag UTF8String]); } @end
static void testURLCache(void) { @autoreleasepool { NSMutableData *m = [NSMutableData data]; OwnURLCache *o = [[OwnURLCache alloc] initWithMemoryCapacity:10000 diskCapacity:0 diskPath:nil]; o.tag = @"T"; printf("%d %lu\n", [o cachedResponseForRequest:[NSURLRequest requestWithURL:[NSURL URLWithString:@"http://a.b"]]] == nil, (unsigned long)[o memoryCapacity]);
  printf("%d %s %d %d\n", [o twice], [NSStringFromClass([o class]) UTF8String], [o isKindOfClass:[NSURLCache class]], [o isMemberOfClass:[OwnURLCache class]]); } }
@interface OwnURLRequest : NSURLRequest @property (nonatomic) int n; @property (nonatomic, copy) NSString *tag; - (int)twice; @end
@implementation OwnURLRequest - (NSString *)HTTPMethod { self.n++; printf("<%s> ", sel_getName(_cmd)); return @"PUT"; }
- (int)twice { return self.n * 2; } - (void)dealloc { printf("dealloc %s\n", [self.tag UTF8String]); } @end
static void testURLRequest(void) { @autoreleasepool { NSMutableData *m = [NSMutableData data]; OwnURLRequest *o = [[OwnURLRequest alloc] initWithURL:[NSURL URLWithString:@"http://a.b/c"]]; o.tag = @"T"; P([o HTTPMethod]); P([[o URL] absoluteString]);
  printf("%d %s %d %d\n", [o twice], [NSStringFromClass([o class]) UTF8String], [o isKindOfClass:[NSURLRequest class]], [o isMemberOfClass:[OwnURLRequest class]]); } }
@interface OwnURLResponse : NSURLResponse @property (nonatomic) int n; @property (nonatomic, copy) NSString *tag; - (int)twice; @end
@implementation OwnURLResponse - (NSString *)MIMEType { self.n++; printf("<%s> ", sel_getName(_cmd)); return [super MIMEType]; }
- (int)twice { return self.n * 2; } - (void)dealloc { printf("dealloc %s\n", [self.tag UTF8String]); } @end
static void testURLResponse(void) { @autoreleasepool { NSMutableData *m = [NSMutableData data]; OwnURLResponse *o = [[OwnURLResponse alloc] initWithURL:[NSURL URLWithString:@"http://a.b/c"] MIMEType:@"text/plain" expectedContentLength:5 textEncodingName:nil]; o.tag = @"T"; P([o MIMEType]); printf("%lld\n", [o expectedContentLength]);
  printf("%d %s %d %d\n", [o twice], [NSStringFromClass([o class]) UTF8String], [o isKindOfClass:[NSURLResponse class]], [o isMemberOfClass:[OwnURLResponse class]]); } }
@interface OwnXMLDocument : NSXMLDocument @property (nonatomic) int n; @property (nonatomic, copy) NSString *tag; - (int)twice; @end
@implementation OwnXMLDocument - (NSString *)XMLString { self.n++; printf("<%s> ", sel_getName(_cmd)); return [super XMLString]; }
- (int)twice { return self.n * 2; } - (void)dealloc { printf("dealloc %s\n", [self.tag UTF8String]); } @end
static void testXMLDocument(void) { @autoreleasepool { NSMutableData *m = [NSMutableData data]; OwnXMLDocument *o = [[OwnXMLDocument alloc] initWithXMLString:@"<a/>" options:0 error:NULL]; o.tag = @"T"; P([o XMLString]); P([[o rootElement] name]);
  printf("%d %s %d %d\n", [o twice], [NSStringFromClass([o class]) UTF8String], [o isKindOfClass:[NSXMLDocument class]], [o isMemberOfClass:[OwnXMLDocument class]]); } }
@interface OwnXMLElement : NSXMLElement @property (nonatomic) int n; @property (nonatomic, copy) NSString *tag; - (int)twice; @end
@implementation OwnXMLElement - (NSString *)stringValue { self.n++; printf("<%s> ", sel_getName(_cmd)); return [super stringValue]; }
- (int)twice { return self.n * 2; } - (void)dealloc { printf("dealloc %s\n", [self.tag UTF8String]); } @end
static void testXMLElement(void) { @autoreleasepool { NSMutableData *m = [NSMutableData data]; OwnXMLElement *o = [[OwnXMLElement alloc] initWithName:@"e"]; o.tag = @"T"; [o addChild:[NSXMLNode textWithStringValue:@"hi"]]; P([o stringValue]); P([o XMLString]); P([o name]);
  printf("%d %s %d %d\n", [o twice], [NSStringFromClass([o class]) UTF8String], [o isKindOfClass:[NSXMLElement class]], [o isMemberOfClass:[OwnXMLElement class]]); } }
int main(void) { printf("-- NSByteCountFormatter\n"); testByteCountFormatter(); printf("-- NSCache\n"); testCache(); printf("-- NSCoder\n"); testCoder(); printf("-- NSCondition\n"); testCondition(); printf("-- NSConditionLock\n"); testConditionLock(); printf("-- NSDateComponents\n"); testDateComponents(); printf("-- NSDateFormatter\n"); testDateFormatter(); printf("-- NSFileManager\n"); testFileManager(); printf("-- NSHTTPURLResponse\n"); testHTTPURLResponse(); printf("-- NSLock\n"); testLock(); printf("-- NSMutableURLRequest\n"); testMutableURLRequest(); printf("-- NSNotificationCenter\n"); testNotificationCenter(); printf("-- NSProcessInfo\n"); testProcessInfo(); printf("-- NSProgress\n"); testProgress(); printf("-- NSRecursiveLock\n"); testRecursiveLock(); printf("-- NSScanner\n"); testScanner(); printf("-- NSURL\n"); testURL(); printf("-- NSURLCache\n"); testURLCache(); printf("-- NSURLRequest\n"); testURLRequest(); printf("-- NSURLResponse\n"); testURLResponse(); printf("-- NSXMLDocument\n"); testXMLDocument(); printf("-- NSXMLElement\n"); testXMLElement(); return 0; }
