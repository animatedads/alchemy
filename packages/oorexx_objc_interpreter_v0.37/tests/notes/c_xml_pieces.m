// expect XML_PIECES 6
#import <Foundation/Foundation.h>
#import <objc/runtime.h>
@interface D : NSObject <NSXMLParserDelegate> @end @implementation D - (void)parser:(id)p foundCharacters:(NSString *)s { } @end
int main(void) { @autoreleasepool {
NSXMLParser *p = [[NSXMLParser alloc] initWithData:[@"<a>x&amp;y</a>" dataUsingEncoding:4]]; D *d = [D new]; p.delegate = d; [p parse];
} return 0; }
