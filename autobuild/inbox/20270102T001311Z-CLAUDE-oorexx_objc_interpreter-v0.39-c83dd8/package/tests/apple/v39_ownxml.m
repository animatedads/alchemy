// -fno-objc-arc  an element of one's own in a tree: put in, found again as itself, let go. GNUstep finds a plain copy of it; Apple's XPath gives the node itself
#import <Foundation/Foundation.h>
@interface Cell : NSXMLElement @end
@implementation Cell
- (int) width { return [[[self attributeForName: @"w"] stringValue] intValue]; }
- (void) dealloc { printf("cell gone\n"); [super dealloc]; }
@end
int main(void) { NSAutoreleasePool *p = [NSAutoreleasePool new];
  NSXMLElement *r = [[NSXMLElement alloc] initWithName: @"row"]; Cell *c = [[Cell alloc] initWithName: @"cell" stringValue: @"x"]; [c addAttribute: [NSXMLNode attributeWithName: @"w" stringValue: @"12"]];
  [r addChild: c]; [c release]; printf("%d %s\n", [(Cell *)[r childAtIndex: 0] width], [[r XMLString] UTF8String]); printf("%d\n", [[[r nodesForXPath: @"cell[@w > 10]" error: NULL] lastObject] isKindOfClass: [Cell class]]);
  [p drain]; p = [NSAutoreleasePool new]; [r release]; [p drain]; printf("end\n"); return 0; }
