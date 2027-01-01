// the XML tree where a Mac answers otherwise than GNUstep. Judged by Apple's documentation, the remarks on Darwin in Swift's own Foundation and its tests, and what GNUstep's tests hope for
#import <Foundation/Foundation.h>
static const char *S(NSString *t) { return t ? [t UTF8String] : "(nil)"; }
int main(void) { @autoreleasepool { NSError *e = nil;
  NSXMLDocument *d = [[NSXMLDocument alloc] initWithXMLString: @"<?xml version='1.0' encoding='UTF-8'?><r><k><![CDATA[a<b]]> tail</k> <j>x<!--c--></j></r>" options: 0 error: &e]; NSXMLElement *r = [d rootElement];
  printf("text and comment have no name: %s %s\n", S([[[r childAtIndex: 0] childAtIndex: 0] name]), S([[[r childAtIndex: 1] childAtIndex: 1] name]));
  printf("comments are in the string value: %s\n", S([[r childAtIndex: 1] stringValue]));
  printf("CDATA is not kept unless asked for: %s\n", S([d XMLString]));
  d = [[NSXMLDocument alloc] initWithXMLString: @"<r><k><![CDATA[a<b]]> tail</k> <j/></r>" options: NSXMLNodePreserveCDATA | NSXMLNodePreserveWhitespace error: &e]; [d setCharacterEncoding: @"UTF-8"]; printf("asked for: %s, %lu children\n", S([d XMLString]), (unsigned long)[[d rootElement] childCount]);
  printf("nothing found is an empty array: %lu %d\n", (unsigned long)[[d nodesForXPath: @"//nope" error: &e] count], [d nodesForXPath: @"//nope" error: &e] != nil);
  NSXMLElement *f = [NSXMLElement elementWithName: @"f"]; printf("no attributes is nil, no children is an empty array: %d %d\n", [f attributes] == nil, [f children] != nil);
  [f addAttribute: [NSXMLNode attributeWithName: @"z" stringValue: @"1"]]; [f addAttribute: [NSXMLNode attributeWithName: @"z" stringValue: @"2"]]; printf("the second of a name replaces the first: %s\n", S([f XMLString]));
  [f addNamespace: [NSXMLNode namespaceWithName: @"g" stringValue: @"u:g"]]; [f addChild: [NSXMLNode elementWithName: @"w" URI: @"u:g"]]; printf("made with a URI: written %s, found as g:w %lu, as w %lu\n", S([f XMLString]), (unsigned long)[[f elementsForName: @"g:w"] count], (unsigned long)[[f elementsForName: @"w"] count]);
  [f setObjectValue: @12]; printf("a number as object value: %s\n", S([f stringValue]));
  d = [[NSXMLDocument alloc] initWithXMLString: @"<r><a>1<b>2</b></a><c/></r>" options: 0 error: &e]; NSXMLNode *n = d; while ([n nextNode]) { n = [n nextNode]; printf("%d ", (int)[n kind]); } while ([n previousNode]) { n = [n previousNode]; printf("%d ", (int)[n kind]); } printf("\n");
  e = nil; d = [[NSXMLDocument alloc] initWithXMLString: @"<a></b>" options: 0 error: &e]; printf("%d %s %ld\n", d == nil, S([e domain]), (long)[e code]);
} return 0; }
