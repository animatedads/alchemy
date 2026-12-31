#import "Node.h"
#import "Context.h"
@interface Template : NSObject + (BlockNode *)parse:(NSString *)src; @end
@implementation Template
+ (BlockNode *)parse:(NSString *)src {
    NSScanner *s = [NSScanner scannerWithString:src]; [s setCharactersToBeSkipped:nil]; BlockNode *root = [BlockNode nodeWithArguments:nil line:1]; NSMutableArray *stack = [NSMutableArray arrayWithObject:root]; NSUInteger line = 1;
    while (![s isAtEnd]) { NSString *t = nil, *body = nil;
        if ([s scanUpToString:@"{" intoString:&t]) { TextNode *n = [[TextNode alloc] initWithText:t]; [[stack lastObject] addKid:n]; [n release]; line += [[t componentsSeparatedByString:@"\n"] count] - 1; }
        if ([s scanString:@"{{" intoString:NULL]) { [s scanUpToString:@"}}" intoString:&body]; [s scanString:@"}}" intoString:NULL]; NSMutableArray *a = [NSMutableArray array]; for (NSString *w in [body componentsSeparatedByString:@"|"]) [a addObject:[w stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceCharacterSet]]]; [[stack lastObject] addKid:[ExprNode nodeWithArguments:a line:line]]; }
        else if ([s scanString:@"{%" intoString:NULL]) { [s scanUpToString:@"%}" intoString:&body]; [s scanString:@"%}" intoString:NULL]; NSArray *w = [[body componentsSeparatedByCharactersInSet:[NSCharacterSet whitespaceCharacterSet]] filteredArrayUsingPredicate:[NSPredicate predicateWithFormat:@"length > 0"]]; NSString *tag = [w objectAtIndex:0];
            if ([tag hasPrefix:@"end"]) { if ([stack count] < 2) [NSException raise:@"TemplateError" format:@"line %lu: stray %@", (unsigned long)line, tag]; [stack removeLastObject]; }
            else if ([tag isEqual:@"else"]) [[stack lastObject] performSelector:@selector(otherwise)];
            else { Class k = [Node classForTag:tag]; if (!k) [NSException raise:@"TemplateError" format:@"line %lu: unknown tag %@", (unsigned long)line, tag]; Node *n = [k nodeWithArguments:[w subarrayWithRange:NSMakeRange(1, [w count] - 1)] line:line]; [[stack lastObject] addKid:n]; if ([n takesBody]) [stack addObject:n]; } }
        else if ([s scanString:@"{" intoString:&t]) { TextNode *n = [[[TextNode alloc] initWithText:t] autorelease]; [[stack lastObject] addKid:n]; } }
    if ([stack count] > 1) [NSException raise:@"TemplateError" format:@"%@ is never closed", [[stack lastObject] class]]; return root; }
@end
int main(void) { @autoreleasepool {
    NSDictionary *d = @{ @"user": @{ @"name": @"Ann <admin>", @"tags": @[] }, @"items": @[ @{ @"n": @"tea", @"p": @1.5 }, @{ @"n": @"jam & \"cream\"", @"p": @12 } ], @"none": [NSNull null], @"word": @"héllo" };
    NSArray *ts = @[ @"Dear {{ user.name | escape }},\n{% for i in items %}{{loop.index}}. {{i.n|upper|escape}} {{ i.p | money }}{% if not loop.last %}; {% end %}{% endfor %}\nn={{items.size}} {{items.1.n}} {{items.7}}{ x }", @"{% if user.tags %}tags{% else %}no tags{% endif %}{% if none %}!{% endif %} {{ word.length }} {{ word.nope }}", @"a\n\n{{ x | shout }}", @"{% for a b %}", @"{% if word %}", @"x\n{% end %}", @"{% loop %}" ];
    for (NSString *t in ts) { @try { NSMutableString *o = [NSMutableString string]; [[Template parse:t] renderInto:o context:[Context contextWithDictionary:d]]; printf("[%s]\n", o.UTF8String); } @catch (NSException *e) { printf("%s: %s\n", e.name.UTF8String, e.reason.UTF8String); } } } return 0; }
