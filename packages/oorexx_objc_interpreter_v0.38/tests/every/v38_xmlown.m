// -fno-objc-arc  who keeps whom: a parent keeps its children, a child does not keep its parent
#import <Foundation/Foundation.h>
int main(void) { NSAutoreleasePool *p = [NSAutoreleasePool new];
  NSXMLElement *r = [[NSXMLElement alloc] initWithName: @"r"], *c = [[NSXMLElement alloc] initWithName: @"c"]; [r addChild: c]; [c release];
  NSXMLNode *a = [[NSXMLNode attributeWithName: @"a" stringValue: @"1"] retain]; [r addAttribute: a];
  printf("%d %d\n", [c parent] == r, [a parent] == r); [c retain]; [r release]; printf("%d %d %s %s\n", [c parent] == nil, [a parent] == nil, [[c XMLString] UTF8String], [[a XMLString] UTF8String]); [a release];
  NSXMLDocument *d = [[NSXMLDocument alloc] initWithRootElement: c]; [c release]; printf("%d\n", [c rootDocument] == d); NSXMLElement *t = [[d rootElement] retain]; [t detach]; printf("%d %lu\n", [t parent] == nil, (unsigned long)[d childCount]); [d release];
  NSXMLDocument *e = [[NSXMLDocument alloc] initWithXMLString: @"<x xmlns:q='u:q'><q:y><z/></q:y></x>" options: 0 error: NULL]; NSXMLElement *y = [(NSXMLElement *)[[e rootElement] childAtIndex: 0] retain]; [e release]; printf("%s %s %d\n", [[y name] UTF8String], [[y URI] UTF8String], [y parent] == nil); [y release];
  [t release]; [p drain]; printf("done\n"); return 0; }
