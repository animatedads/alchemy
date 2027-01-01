// a parts catalogue kept as XML: loaded, searched, edited, saved, loaded again
#import <Foundation/Foundation.h>
@interface Part : NSObject
@property (nonatomic, copy) NSString *ident, *title; @property (nonatomic) double price; @property (nonatomic, strong) NSArray<NSString *> *tags;
+ (instancetype)partWithElement:(NSXMLElement *)e;
- (NSXMLElement *)element;
@end
@implementation Part
+ (instancetype)partWithElement:(NSXMLElement *)e {
  Part *p = [[self alloc] init]; p.ident = [[e attributeForName:@"id"] stringValue];
  p.title = [[[e elementsForName:@"title"] firstObject] stringValue]; p.price = [[[[e elementsForName:@"price"] lastObject] stringValue] doubleValue];
  NSMutableArray *t = [NSMutableArray array]; NSError *err = nil;
  for (NSXMLElement *x in [e nodesForXPath:@"tags/tag" error:&err]) [t addObject:x.stringValue]; p.tags = t; return p; }
- (NSXMLElement *)element {
  NSXMLElement *e = [NSXMLElement elementWithName:@"part"]; [e addAttribute:[NSXMLNode attributeWithName:@"id" stringValue:self.ident]];
  [e addChild:[NSXMLElement elementWithName:@"title" stringValue:self.title]]; [e addChild:[NSXMLElement elementWithName:@"price" stringValue:[NSString stringWithFormat:@"%.2f", self.price]]];
  NSXMLElement *t = [NSXMLElement elementWithName:@"tags"]; for (NSString *s in self.tags) [t addChild:[NSXMLElement elementWithName:@"tag" stringValue:s]]; [e addChild:t]; return e; }
- (NSString *)description { return [NSString stringWithFormat:@"%@ '%@' %.2f (%@)", self.ident, self.title, self.price, [self.tags componentsJoinedByString:@","]]; }
@end
static void walk(NSXMLNode *n, NSMutableDictionary *seen) { if (n.kind == NSXMLElementKind) seen[n.name] = @([seen[n.name] intValue] + 1); for (NSXMLNode *k in n.children) walk(k, seen); }
int main(int argc, const char *argv[]) { @autoreleasepool {
  NSString *xml = @"<?xml version=\"1.0\" encoding=\"utf-8\"?>\n<catalogue updated=\"2026-12-01\">\n  <part id=\"A1\">\n    <title>Nuts &amp; bolts</title>\n    <price>1.50</price>\n    <tags><tag>small</tag><tag>steel</tag></tags>\n  </part>\n  <part id=\"B2\">\n    <title>Caf\u00e9 table</title>\n    <price>89.9</price>\n    <tags/>\n  </part>\n</catalogue>";
  NSError *error = nil; NSXMLDocument *doc = [[NSXMLDocument alloc] initWithData:[xml dataUsingEncoding:NSUTF8StringEncoding] options:0 error:&error];
  if (!doc) { NSLog(@"%@", error); return 1; }
  NSXMLElement *root = doc.rootElement; NSMutableArray *parts = [NSMutableArray array];
  for (NSXMLElement *e in [root elementsForName:@"part"]) [parts addObject:[Part partWithElement:e]];
  printf("%s\n", [[parts componentsJoinedByString:@"; "] UTF8String]);
  Part *n = [[Part alloc] init]; n.ident = @"C3"; n.title = @"<Widget> \"x\""; n.price = 3; n.tags = @[@"new"]; [root insertChild:[n element] atIndex:1];
  NSXMLElement *dear = [[doc nodesForXPath:@"/catalogue/part[price > 50]" error:&error] firstObject]; [[[dear elementsForName:@"price"] firstObject] setStringValue:@"79.90"]; [dear addAttribute:[NSXMLNode attributeWithName:@"sale" stringValue:@"yes"]];
  [[root attributeForName:@"updated"] setStringValue:@"2027-01-01"];
  for (NSXMLNode *t in [doc nodesForXPath:@"//tag[.='small']" error:NULL]) [t detach];
  NSData *data = [doc XMLDataWithOptions:NSXMLNodePrettyPrint]; NSString *path = @"/tmp/v38catalogue.xml"; printf("%d\n", [data writeToFile:path atomically:YES]);
  printf("%s\n", [[[NSString alloc] initWithData:data encoding:NSUTF8StringEncoding] UTF8String]);
  NSXMLDocument *again = [[NSXMLDocument alloc] initWithContentsOfURL:[NSURL fileURLWithPath:path] options:0 error:&error]; printf("%d %d\n", again != nil, [[again rootElement] isEqual:root]);
  NSMutableDictionary *seen = [NSMutableDictionary dictionary]; walk(again, seen); for (NSString *k in [[seen allKeys] sortedArrayUsingSelector:@selector(compare:)]) printf("%s=%d ", [k UTF8String], [seen[k] intValue]); printf("\n");
  NSArray *kids = [[root children] sortedArrayUsingComparator:^(NSXMLElement *a, NSXMLElement *b) { return [[[a attributeForName:@"id"] stringValue] compare:[[b attributeForName:@"id"] stringValue] options:NSBackwardsSearch] * -1; }];
  [root setChildren:nil]; for (NSXMLNode *k in kids) [root addChild:k]; printf("%s\n", [[[root nodesForXPath:@"part/@id" error:NULL] valueForKey:@"stringValue"] componentsJoinedByString:@">"].UTF8String);
  double sum = 0; for (NSXMLNode *p in [root nodesForXPath:@".//price/text()" error:NULL]) sum += p.stringValue.doubleValue; printf("%.2f\n", sum);
} return 0; }
