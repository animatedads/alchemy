// expect XML_PREFIX 6
#import <Foundation/Foundation.h>
#import <objc/runtime.h>
@interface D : NSObject <NSXMLParserDelegate> @end @implementation D - (void)parser:(id)p didStartElement:(id)e namespaceURI:(id)u qualifiedName:(id)q attributes:(id)a { } @end
int main(void) { @autoreleasepool {
NSXMLParser *p = [[NSXMLParser alloc] initWithData:[@"<q:a/>" dataUsingEncoding:4]]; p.shouldProcessNamespaces = YES; D *d = [D new]; p.delegate = d; [p parse];
} return 0; }
