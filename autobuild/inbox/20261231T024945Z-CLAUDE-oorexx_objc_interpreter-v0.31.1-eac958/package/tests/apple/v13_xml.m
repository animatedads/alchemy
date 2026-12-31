#import <Foundation/Foundation.h>
@interface P : NSObject <NSXMLParserDelegate> { NSMutableString *t; } @end
@implementation P
- (void)parserDidStartDocument:(NSXMLParser *)p { printf("start\n"); t = [NSMutableString new]; }
- (void)parser:(NSXMLParser *)p didStartElement:(NSString *)n namespaceURI:(NSString *)u qualifiedName:(NSString *)q attributes:(NSDictionary *)a { [t setString:@""]; printf("<%s %s", n.UTF8String, u ? u.UTF8String : "-"); for (NSString *k in [a.allKeys sortedArrayUsingSelector:@selector(compare:)]) printf(" %s=%s", k.UTF8String, [a[k] UTF8String]); printf("\n"); }
- (void)parser:(NSXMLParser *)p foundCharacters:(NSString *)s { [t appendString:s]; }
- (void)parser:(NSXMLParser *)p foundComment:(NSString *)s { printf("comment %s\n", s.UTF8String); }
- (void)parser:(NSXMLParser *)p didEndElement:(NSString *)n namespaceURI:(NSString *)u qualifiedName:(NSString *)q { printf(">%s [%s]\n", n.UTF8String, [t stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]].UTF8String); [t setString:@""]; if ([n isEqual:@"stop"]) [p abortParsing]; }
- (void)parserDidEndDocument:(NSXMLParser *)p { printf("end\n"); }
- (void)parser:(NSXMLParser *)p parseErrorOccurred:(NSError *)e { printf("error %ld\n", (long)e.code); }
@end
static void go(NSString *s, BOOL ns) { P *d = [P new]; NSXMLParser *x = [[NSXMLParser alloc] initWithData:[s dataUsingEncoding:NSUTF8StringEncoding]]; x.delegate = d; x.shouldProcessNamespaces = ns; BOOL ok = [x parse]; printf("%d %d\n", ok, x.parserError == nil); }
int main(void) { @autoreleasepool {
 go(@"<?xml version=\"1.0\"?>\n<!-- a list -->\n<list size='2' kind=\"a &amp; b\">\n <item id=\"1\">one &lt; two</item>\n <empty/>\n <item>caf\u00e9 &#65;&#x42;</item>\n</list>\n", NO);
 go(@"<a xmlns=\"urn:x\" xmlns:p=\"urn:p\"><p:b>t</p:b></a>", YES);
 go(@"<a><b></a>", NO); go(@"<a>", NO); go(@"", NO);
} return 0; }
