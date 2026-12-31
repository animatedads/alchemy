#import <Foundation/Foundation.h>
/* reading XML into objects, writing a report with attributed text and patterns */
@interface Book : NSObject @property (copy) NSString *title, *author, *isbn; @property int year; @property (retain) NSMutableArray *subjects; @end
@implementation Book - (id)init { if ((self = [super init])) _subjects = [NSMutableArray new]; return self; } @end
@interface Reader : NSObject <NSXMLParserDelegate> @property (strong) NSMutableArray<Book *> *books; @property (strong) Book *now; @property (strong) NSMutableString *text; @property int depth, deepest; @property (copy) NSString *trouble; @end
@implementation Reader
- (void)parserDidStartDocument:(NSXMLParser *)p { self.books = [NSMutableArray array]; }
- (void)parser:(NSXMLParser *)p didStartElement:(NSString *)n namespaceURI:(NSString *)u qualifiedName:(NSString *)q attributes:(NSDictionary<NSString *, NSString *> *)a {
  self.depth++; self.deepest = MAX(self.deepest, self.depth); self.text = [NSMutableString string];
  if ([n isEqualToString:@"book"]) { self.now = [Book new]; self.now.isbn = a[@"isbn"]; self.now.year = [a[@"year"] intValue]; }
}
- (void)parser:(NSXMLParser *)p foundCharacters:(NSString *)s { [self.text appendString:s]; }
- (void)parser:(NSXMLParser *)p didEndElement:(NSString *)n namespaceURI:(NSString *)u qualifiedName:(NSString *)q {
  self.depth--; NSString *t = [self.text stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
  if ([@[@"title", @"author"] containsObject:n]) [self.now setValue:t forKey:n]; else if ([n isEqual:@"subject"]) [self.now.subjects addObject:t]; else if ([n isEqual:@"book"]) { [self.books addObject:self.now]; self.now = nil; }
  self.text = [NSMutableString string];
}
- (void)parser:(NSXMLParser *)p parseErrorOccurred:(NSError *)e { self.trouble = [NSString stringWithFormat:@"line %ld", (long)p.lineNumber]; }
@end
int main(void) {
  @autoreleasepool {
    NSString *x = @"<?xml version=\"1.0\"?>\n<!-- shelf -->\n<shelf>\n <book isbn='0-306-40615-2' year=\"1980\"><title>Salt &amp; Light</title><author>Ada B.</author><subject>physics</subject><subject>sea</subject></book>\n <book isbn=\"3-16-148410-0\" year=\"1999\"><title>A &lt;b&gt; C &#x263A;</title><author>Bo\n   Li</author></book>\n</shelf>";
    NSXMLParser *p = [[NSXMLParser alloc] initWithData:[x dataUsingEncoding:NSUTF8StringEncoding]]; Reader *r = [Reader new]; p.delegate = r; printf("%d %lu %d\n", [p parse], (unsigned long)r.books.count, r.deepest);
    for (Book *b in r.books) printf("%-16s|%-10s|%d|%s|%s\n", b.title.UTF8String, [b.author stringByReplacingOccurrencesOfString:@"\\s+" withString:@" " options:NSRegularExpressionSearch range:NSMakeRange(0, b.author.length)].UTF8String, b.year, [b.subjects componentsJoinedByString:@","].UTF8String, b.isbn.UTF8String);
    NSRegularExpression *re = [NSRegularExpression regularExpressionWithPattern:@"(\\d+)-(\\d+)-(\\d+)-([\\dX])" options:0 error:NULL];
    for (Book *b in r.books) { NSTextCheckingResult *m = [re firstMatchInString:b.isbn options:0 range:NSMakeRange(0, b.isbn.length)]; int sum = 0, w = 10; for (NSUInteger i = 0; i < b.isbn.length; i++) { unichar c = [b.isbn characterAtIndex:i]; if (c != '-') sum += w-- * (c == 'X' ? 10 : c - '0'); } printf("%s %d %s\n", [b.isbn substringWithRange:[m rangeAtIndex:3]].UTF8String, (int)m.numberOfRanges, sum % 11 ? "bad" : "good"); }
    printf("%s\n", [re stringByReplacingMatchesInString:@"isbn 0-306-40615-2 and 3-16-148410-0" options:0 range:NSMakeRange(0, 36) withTemplate:@"$4:$1"].UTF8String);
    NSXMLParser *q = [[NSXMLParser alloc] initWithData:[@"<a>\n<b>\n</a>" dataUsingEncoding:NSUTF8StringEncoding]]; Reader *s = [Reader new]; q.delegate = s; printf("%d %d\n", [q parse], s.trouble != nil);
    NSMutableAttributedString *a = [[NSMutableAttributedString alloc] initWithString:@"red and blue"]; [a addAttribute:@"colour" value:@"r" range:NSMakeRange(0, 3)]; [a addAttribute:@"colour" value:@"b" range:NSMakeRange(8, 4)]; [a addAttribute:@"bold" value:@YES range:NSMakeRange(0, 7)]; [a replaceCharactersInRange:NSMakeRange(4, 3) withString:@"&"];
    NSRange g; for (NSUInteger i = 0; i < a.length; i = NSMaxRange(g)) { NSDictionary *d = [a attributesAtIndex:i effectiveRange:&g]; printf("%lu+%lu %s%s\n", (unsigned long)g.location, (unsigned long)g.length, [d[@"colour"] UTF8String] ?: "-", d[@"bold"] ? "*" : ""); }
  }
  return 0;
}
