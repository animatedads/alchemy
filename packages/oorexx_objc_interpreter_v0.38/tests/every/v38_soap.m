// a SOAP envelope, a reply, a feed made into a list, a property list with its DOCTYPE
#import <Foundation/Foundation.h>
@interface NSXMLElement (Short) - (NSString *)text:(NSString *)name; - (void)add:(NSString *)name :(NSString *)value; @end
@implementation NSXMLElement (Short)
- (NSString *)text:(NSString *)name { return [[[self elementsForName:name] firstObject] stringValue]; }
- (void)add:(NSString *)name :(NSString *)value { [self addChild:[[NSXMLElement alloc] initWithName:name stringValue:value]]; }
@end
int main(void) { @autoreleasepool {
  NSXMLElement *env = [NSXMLElement elementWithName:@"soap:Envelope"]; [env addNamespace:[NSXMLNode namespaceWithName:@"soap" stringValue:@"http://schemas.xmlsoap.org/soap/envelope/"]];
  NSXMLElement *body = [NSXMLElement elementWithName:@"soap:Body"]; [env addChild:body]; NSXMLElement *call = [NSXMLElement elementWithName:@"GetPrice"]; [call addNamespace:[NSXMLNode namespaceWithName:@"" stringValue:@"urn:prices"]]; [body addChild:call]; [call add:@"Item" :@"Tea & cake"]; [call add:@"Count" :@"3"];
  NSXMLDocument *d = [[NSXMLDocument alloc] initWithRootElement:env]; d.version = @"1.0"; d.characterEncoding = @"utf-8"; printf("%s\n", d.XMLString.UTF8String);
  printf("%lu %s\n", (unsigned long)[[d nodesForXPath:@"/soap:Envelope/soap:Body/*" error:NULL] count], [[call URI] UTF8String]);
  NSError *e = nil; NSXMLDocument *reply = [[NSXMLDocument alloc] initWithXMLString:@"<s:Envelope xmlns:s='http://schemas.xmlsoap.org/soap/envelope/'><s:Body><r xmlns='urn:prices'><Price cur='GBP'>12.50</Price><Price cur='EUR'>14</Price></r></s:Body></s:Envelope>" options:NSXMLNodeOptionsNone error:&e];
  for (NSXMLElement *p in [[[[[reply rootElement] childAtIndex:0] childAtIndex:0] children] objectEnumerator]) printf("%s %s %s\n", p.localName.UTF8String, [[p attributeForName:@"cur"] stringValue].UTF8String, p.stringValue.UTF8String);
  printf("%lu\n", (unsigned long)[[reply nodesForXPath:@"//*[local-name()='Price' and @cur='EUR']" error:&e] count]);
  NSXMLDocument *feed = [[NSXMLDocument alloc] initWithXMLString:@"<rss><channel><title>News</title><item><title>One</title><pubDate>1</pubDate></item><item><title>Two</title><pubDate>2</pubDate></item></channel></rss>" options:0 error:&e];
  NSXMLElement *html = [NSXMLElement elementWithName:@"ul"]; for (NSXMLElement *i in [feed nodesForXPath:@"//item" error:&e]) { NSXMLElement *li = [NSXMLElement elementWithName:@"li"]; NSXMLElement *c = [[[i elementsForName:@"title"] firstObject] copy]; [c setName:@"b"]; [li addChild:c]; [li addChild:[NSXMLNode textWithStringValue:[@" on " stringByAppendingString:[i text:@"pubDate"]]]]; [html addChild:li]; }
  printf("%s\n%s\n", html.XMLString.UTF8String, [[feed rootElement] XMLString].UTF8String);
  NSXMLNode *n = [feed rootElement]; int depth = 0; while (n) { if ((int)n.level > depth) depth = (int)n.level; n = n.nextNode; } printf("%d\n", depth);
  @try { [html addChild:[[feed nodesForXPath:@"//item" error:NULL] firstObject]]; } @catch (NSException *x) { printf("%s\n", x.name.UTF8String); }
  NSXMLDocument *pl = [[NSXMLDocument alloc] initWithXMLString:@"<?xml version=\"1.0\" encoding=\"utf-8\"?>\n<!DOCTYPE plist PUBLIC \"-//Apple//DTD PLIST 1.0//EN\" \"http://www.apple.com/DTDs/PropertyList-1.0.dtd\">\n<plist version=\"1.0\"><dict><key>a</key><integer>1</integer></dict></plist>" options:0 error:&e]; printf("%s\n", pl ? pl.XMLString.UTF8String : "nil");
} return 0; }
