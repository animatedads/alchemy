#import <Foundation/Foundation.h>
// every stage a program of the ordinary kind: a small feed reader, written before trying it
@interface Item : NSObject @property (copy) NSString *title; @property (copy) NSString *link; @property (strong) NSDate *when; @end
@implementation Item - (NSString *)description { return [NSString stringWithFormat:@"%@ <%@>", self.title, self.link]; } @end
@interface Feed : NSObject <NSXMLParserDelegate> @property (strong) NSMutableArray<Item *> *items; @property (strong) NSError *error; @property (strong) Item *now; @property (strong) NSMutableString *text; - (BOOL)read:(NSData *)d; @end
@implementation Feed
- (instancetype)init { if ((self = [super init])) { _items = [NSMutableArray array]; _text = [NSMutableString string]; } return self; }
- (BOOL)read:(NSData *)d { NSXMLParser *p = [[NSXMLParser alloc] initWithData:d]; p.delegate = self; BOOL ok = [p parse]; self.error = p.parserError; return ok; }
- (void)parser:(NSXMLParser *)p didStartElement:(NSString *)e namespaceURI:(NSString *)n qualifiedName:(NSString *)q attributes:(NSDictionary<NSString *, NSString *> *)a { self.text = [NSMutableString string]; if ([e isEqualToString:@"item"]) self.now = [Item new]; }
- (void)parser:(NSXMLParser *)p foundCharacters:(NSString *)s { [self.text appendString:s]; }
- (void)parser:(NSXMLParser *)p foundCDATA:(NSData *)d { [self.text appendString:[[NSString alloc] initWithData:d encoding:NSUTF8StringEncoding]]; }
- (void)parser:(NSXMLParser *)p didEndElement:(NSString *)e namespaceURI:(NSString *)n qualifiedName:(NSString *)q {
  if (!self.now) return;
  if ([e isEqualToString:@"title"]) self.now.title = self.text; else if ([e isEqualToString:@"link"]) self.now.link = self.text;
  else if ([e isEqualToString:@"pubDate"]) { NSDateFormatter *f = [NSDateFormatter new]; f.locale = [NSLocale localeWithLocaleIdentifier:@"en_US_POSIX"]; f.dateFormat = @"EEE, dd MMM yyyy HH:mm:ss Z"; self.now.when = [f dateFromString:self.text]; }
  else if ([e isEqualToString:@"item"]) { [self.items addObject:self.now]; self.now = nil; }
}
@end
int main(void) { @autoreleasepool {
  NSString *x = @"<?xml version=\"1.0\" encoding=\"UTF-8\"?><rss version=\"2.0\"><channel><title>News</title>"
    "<item><title>First &amp; last</title><link>http://a.example/1</link><pubDate>Sat, 26 Dec 2026 14:28:00 +0000</pubDate></item>"
    "<item><title><![CDATA[<b>Bold</b>]]></title><link>http://a.example/2</link><pubDate>Fri, 25 Dec 2026 09:00:00 +0100</pubDate></item></channel></rss>";
  Feed *f = [Feed new]; if (![f read:[x dataUsingEncoding:NSUTF8StringEncoding]]) { printf("bad: %ld\n", (long)f.error.code); return 1; }
  [f.items sortUsingComparator:^NSComparisonResult(Item *a, Item *b) { return [a.when compare:b.when]; }];
  for (Item *i in f.items) printf("%s %.0f\n", i.description.UTF8String, i.when.timeIntervalSince1970);
  Feed *g = [Feed new]; printf("%d %d %s\n", [g read:[@"<rss><item></rss>" dataUsingEncoding:NSUTF8StringEncoding]], g.error != nil, g.error.domain.UTF8String);
  NSOutputStream *o = [NSOutputStream outputStreamToMemory]; [o open]; NSError *e = nil; NSInteger n = [NSJSONSerialization writeJSONObject:@{@"n": @(f.items.count)} toStream:o options:0 error:&e]; [o close]; printf("%ld %s\n", (long)n, [[NSString alloc] initWithData:[o propertyForKey:NSStreamDataWrittenToMemoryStreamKey] encoding:NSUTF8StringEncoding].UTF8String);
} return 0; }
