#import <Foundation/Foundation.h>
@interface Feed : NSObject <NSXMLParserDelegate>
@property (nonatomic, copy) void (^onItem)(NSDictionary *item, BOOL *stop);
- (NSUInteger)read:(NSString *)x error:(NSError **)e;
@end
@implementation Feed { NSMutableDictionary *_item; NSMutableString *_text; NSUInteger _n; }
- (NSUInteger)read:(NSString *)x error:(NSError **)e { _n = 0; NSXMLParser *p = [[NSXMLParser alloc] initWithData:[x dataUsingEncoding:NSUTF8StringEncoding]]; p.delegate = self; if (![p parse] && e) *e = p.parserError; return _n; }
- (void)parser:(NSXMLParser *)p didStartElement:(NSString *)n namespaceURI:(NSString *)u qualifiedName:(NSString *)q attributes:(NSDictionary<NSString *,NSString *> *)a { if ([n isEqualToString:@"item"]) _item = [a mutableCopy]; _text = [NSMutableString string]; }
- (void)parser:(NSXMLParser *)p foundCharacters:(NSString *)s { [_text appendString:s]; }
- (void)parser:(NSXMLParser *)p didEndElement:(NSString *)n namespaceURI:(NSString *)u qualifiedName:(NSString *)q { if ([n isEqual:@"item"]) { _n++; BOOL stop = NO; if (self.onItem) self.onItem([_item copy], &stop); _item = nil; if (stop) [p abortParsing]; } else if (_item) _item[n] = [_text stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]]; }
@end
@interface Shop : NSObject
@property (nonatomic, strong) NSMutableArray<NSDictionary *> *stock;
@property (nonatomic, strong) NSUndoManager *undo;
@property (nonatomic, readonly) NSDecimalNumber *total;
@end
@implementation Shop
+ (NSSet *)keyPathsForValuesAffectingTotal { return [NSSet setWithObject:@"stock"]; }
- (instancetype)init { if (self = [super init]) { _stock = [NSMutableArray new]; _undo = [NSUndoManager new]; _undo.groupsByEvent = NO; } return self; }
- (void)insertObject:(NSDictionary *)o inStockAtIndex:(NSUInteger)i { [[_undo prepareWithInvocationTarget:self] removeObjectFromStockAtIndex:i]; [_stock insertObject:o atIndex:i]; }
- (void)removeObjectFromStockAtIndex:(NSUInteger)i { [[_undo prepareWithInvocationTarget:self] insertObject:_stock[i] inStockAtIndex:i]; [_stock removeObjectAtIndex:i]; }
- (NSDecimalNumber *)total { NSDecimalNumber *t = [NSDecimalNumber zero]; for (NSDictionary *d in _stock) t = [t decimalNumberByAdding:[[NSDecimalNumber decimalNumberWithString:d[@"price"]] decimalNumberByMultiplyingBy:[NSDecimalNumber decimalNumberWithString:d[@"n"] ?: @"1"]]]; return t; }
- (void)group:(void (^)(void))b { [_undo beginUndoGrouping]; b(); [_undo endUndoGrouping]; }
@end
@interface Watch : NSObject @end
@implementation Watch
- (void)observeValueForKeyPath:(NSString *)k ofObject:(id)o change:(NSDictionary *)c context:(void *)x { printf("  %s: %s\n", k.UTF8String, [c[NSKeyValueChangeNewKey] stringValue].UTF8String); }
@end
int main(void) { @autoreleasepool {
  NSString *x = @"<?xml version=\"1.0\"?><shop><item id=\"1\" n=\"3\"><name>Tea &amp; co</name><price>2.45</price></item>\n<item id=\"2\"><name>Pot</name><price> 19.99 </price></item><item id=\"3\" n=\"12\"><name><![CDATA[<Cup>]]></name><price>0.75</price></item></shop>";
  Shop *s = [Shop new]; Watch *w = [Watch new]; Feed *f = [Feed new]; [s addObserver:w forKeyPath:@"total" options:NSKeyValueObservingOptionNew context:NULL];
  __weak Shop *ws = s; NSMutableArray *live = [s mutableArrayValueForKey:@"stock"]; f.onItem = ^(NSDictionary *i, BOOL *stop) { [ws group:^{ [live addObject:i]; }]; };
  NSError *e = nil; printf("%lu\n", (unsigned long)[f read:x error:&e]); [s.undo undo]; [s.undo undo]; [s.undo redo]; printf("%lu %d %d\n", (unsigned long)s.stock.count, s.undo.canUndo, s.undo.canRedo);
  [s removeObserver:w forKeyPath:@"total"]; f.onItem = ^(NSDictionary *i, BOOL *stop) { printf("%s\n", [i[@"name"] UTF8String]); *stop = [i[@"id"] isEqual:@"2"]; }; NSUInteger n = [f read:x error:&e]; printf("%lu %ld\n", (unsigned long)n, (long)e.code);
  f.onItem = nil; e = nil; [f read:@"<a><b></a>" error:&e]; printf("%d\n", e != nil);
  NSSortDescriptor *byPrice = [NSSortDescriptor sortDescriptorWithKey:@"price" ascending:NO comparator:^NSComparisonResult(id a, id b) { return [[NSDecimalNumber decimalNumberWithString:a] compare:[NSDecimalNumber decimalNumberWithString:b]]; }]; printf("%s\n", [[[s.stock sortedArrayUsingDescriptors:@[byPrice]] valueForKey:@"name"] componentsJoinedByString:@" > "].UTF8String);
  NSURLComponents *u = [NSURLComponents componentsWithString:@"https://shop.example/find?q=tea%20pot&page=2#top"]; for (NSURLQueryItem *i in u.queryItems) printf("%s=%s\n", i.name.UTF8String, i.value.UTF8String); u.queryItems = [u.queryItems arrayByAddingObject:[NSURLQueryItem queryItemWithName:@"max" value:@"5 & up"]]; u.fragment = nil; printf("%s\n", u.URL.absoluteString.UTF8String);
  NSOperationQueue *q = [NSOperationQueue new]; q.maxConcurrentOperationCount = 1; __block int sum = 0; NSBlockOperation *a = [NSBlockOperation blockOperationWithBlock:^{ sum += 1; }], *b = [NSBlockOperation blockOperationWithBlock:^{ sum *= 10; }]; [b addDependency:a]; b.completionBlock = ^{ sum += 5; }; [q addOperations:@[b, a] waitUntilFinished:YES]; printf("%d\n", sum >= 10);
  NSMutableData *d = [NSMutableData dataWithLength:4]; ((unsigned char *)d.mutableBytes)[1] = 0xfe; [d appendBytes:"ab" length:2]; printf("%s %s\n", [d base64EncodedStringWithOptions:0].UTF8String, [[[NSData alloc] initWithBase64EncodedString:@"aGk=" options:0] isEqual:[@"hi" dataUsingEncoding:NSASCIIStringEncoding]] ? "hi" : "?");
} return 0; }
