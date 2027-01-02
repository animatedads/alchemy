#import <Foundation/Foundation.h>

@class XMLNode;
@protocol XMLNodeVisitor <NSObject>
- (void)visitNode:(XMLNode *)node depth:(NSUInteger)depth;
@optional
- (void)leaveNode:(XMLNode *)node;
@end

@interface XMLNode : NSObject
@property (nonatomic, copy) NSString *name;
@property (nonatomic, strong) NSMutableString *text;
@property (nonatomic, strong) NSDictionary<NSString *, NSString *> *attributes;
@property (nonatomic, strong) NSMutableArray<XMLNode *> *children;
@property (nonatomic, weak) XMLNode *parent;
- (void)accept:(id<XMLNodeVisitor>)visitor;
- (NSArray<XMLNode *> *)nodesAtPath:(NSString *)path;
@end

@implementation XMLNode
- (instancetype)init {
    self = [super init];
    if (!self) return nil;
    _children = [NSMutableArray new];
    _text = [NSMutableString new];
    return self;
}
- (void)accept:(id<XMLNodeVisitor>)visitor { [self accept:visitor depth:0]; }
- (void)accept:(id<XMLNodeVisitor>)visitor depth:(NSUInteger)depth {
    [visitor visitNode:self depth:depth];
    for (XMLNode *child in self.children) [child accept:visitor depth:depth + 1];
    if ([visitor respondsToSelector:@selector(leaveNode:)]) [visitor leaveNode:self];
}
- (NSArray<XMLNode *> *)nodesAtPath:(NSString *)path {
    NSMutableArray *current = [NSMutableArray arrayWithObject:self];
    for (NSString *step in path.pathComponents) {
        NSMutableArray *next = [NSMutableArray array];
        for (XMLNode *n in current)
            for (XMLNode *c in n.children)
                if ([step isEqualToString:@"*"] || [c.name isEqualToString:step]) [next addObject:c];
        current = next;
    }
    return current;
}
- (NSString *)path {
    NSMutableArray *parts = [NSMutableArray array];
    for (XMLNode *n = self; n; n = n.parent) [parts insertObject:n.name atIndex:0];
    return [@"/" stringByAppendingString:[NSString pathWithComponents:parts]];
}
- (void)dealloc { static int gone; if (++gone == 9) printf("all gone\n"); }
@end

@interface XMLTreeBuilder : NSObject <NSXMLParserDelegate>
@property (nonatomic, strong, readonly) XMLNode *root;
@property (nonatomic, strong, readonly) NSError *error;
+ (XMLNode *)treeFromString:(NSString *)xml error:(NSError **)error;
@end

@implementation XMLTreeBuilder { NSMutableArray<XMLNode *> *_stack; }
+ (XMLNode *)treeFromString:(NSString *)xml error:(NSError **)error {
    XMLTreeBuilder *b = [self new];
    NSXMLParser *parser = [[NSXMLParser alloc] initWithData:[xml dataUsingEncoding:NSUTF8StringEncoding]];
    parser.delegate = b;
    if (![parser parse]) {
        if (error) *error = parser.parserError;
        return nil;
    }
    return b.root;
}
- (void)parserDidStartDocument:(NSXMLParser *)parser { _stack = [NSMutableArray array]; }
- (void)parser:(NSXMLParser *)parser didStartElement:(NSString *)elementName namespaceURI:(NSString *)uri qualifiedName:(NSString *)qName attributes:(NSDictionary<NSString *, NSString *> *)attributeDict {
    XMLNode *n = [XMLNode new];
    n.name = elementName;
    n.attributes = attributeDict;
    XMLNode *top = _stack.lastObject;
    if (top) { n.parent = top; [top.children addObject:n]; } else _root = n;
    [_stack addObject:n];
}
- (void)parser:(NSXMLParser *)parser foundCharacters:(NSString *)string { [_stack.lastObject.text appendString:string]; }
- (void)parser:(NSXMLParser *)parser didEndElement:(NSString *)elementName namespaceURI:(NSString *)uri qualifiedName:(NSString *)qName {
    XMLNode *n = _stack.lastObject;
    NSString *t = [n.text stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
    [n.text setString:t];
    [_stack removeLastObject];
}
@end

@interface Printer : NSObject <XMLNodeVisitor>
@property (nonatomic, readonly) NSString *result;
@end
@implementation Printer { NSMutableString *_s; NSUInteger _open; }
- (instancetype)init { if ((self = [super init])) _s = [NSMutableString string]; return self; }
- (NSString *)result { return [_s copy]; }
- (void)visitNode:(XMLNode *)node depth:(NSUInteger)depth {
    [_s appendFormat:@"%@<%@", [@"" stringByPaddingToLength:depth * 2 withString:@" " startingAtIndex:0], node.name];
    for (NSString *k in [node.attributes keysSortedByValueUsingSelector:@selector(caseInsensitiveCompare:)]) [_s appendFormat:@" %@='%@'", k, node.attributes[k]];
    [_s appendFormat:@">%@\n", node.text];
}
- (void)leaveNode:(XMLNode *)node { _open++; }
@end

int main(void) {
    @autoreleasepool {
        NSString *xml = @"<?xml version=\"1.0\"?>\n<library town=\"Paisley\" since='1950'>\n  <shelf id=\"a\">\n    <book year=\"1851\">Moby &amp; Dick</book>\n    <book year=\"1902\">Kim</book>\n  </shelf>\n  <shelf id=\"b\"><book year=\"1899\">Caf\u00e9 &#x41;</book><box/></shelf>\n  <!-- nothing --><note><![CDATA[a < b]]></note>\n <x/></library>";
        NSError *error = nil;
        XMLNode *root = [XMLTreeBuilder treeFromString:xml error:&error];
        Printer *p = [Printer new];
        [root accept:p];
        printf("%s", p.result.UTF8String);
        NSArray *books = [root nodesAtPath:@"shelf/book"];
        printf("%lu %s\n", (unsigned long)books.count, [[books valueForKey:@"text"] componentsJoinedByString:@"|"].UTF8String);
        NSNumber *avg = [books valueForKeyPath:@"@avg.attributes.year.intValue"];
        printf("%.2f\n", avg.doubleValue);
        printf("%s\n", [[books lastObject] path].UTF8String);
        NSPredicate *old = [NSPredicate predicateWithFormat:@"attributes.year.intValue < %d", 1900];
        printf("%s\n", [[[books filteredArrayUsingPredicate:old] valueForKeyPath:@"@distinctUnionOfObjects.parent.attributes.id"] sortedArrayUsingSelector:@selector(compare:)].description.UTF8String);
        XMLNode *none = [XMLTreeBuilder treeFromString:@"<a><b></a>" error:&error];
        printf("%d %d\n", none == nil, error != nil);
    }
    return 0;
}
