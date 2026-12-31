#import "Graph+Private.h"
static NSUInteger alive;
@interface Edge () @property (nonatomic, readwrite, unsafe_unretained) Node *from, *to; @end
@implementation Edge - (NSString *)description { return [NSString stringWithFormat:@"%@->%@:%g", _from.name, _to.name, _weight]; } @end
@implementation Node
@dynamic edges;
+ (BOOL)supportsSecureCoding { return YES; }
- (instancetype)initWithName:(NSString *)n graph:(Graph *)g { if ((self = [super init])) { _name = [n copy]; _graph = g; _out = [NSMutableArray new]; _mark = -1; } return self; }
- (instancetype)initWithCoder:(NSCoder *)c { return [self initWithName:[c decodeObjectOfClass:NSString.class forKey:@"n"] graph:nil]; } - (void)encodeWithCoder:(NSCoder *)c { [c encodeObject:_name forKey:@"n"]; }
- (id)copyWithZone:(NSZone *)z { return self; } - (NSArray *)edges { return [_out copy]; } - (NSString *)description { return [NSString stringWithFormat:@"<%@ %@>", self.class, _name]; }
@end
@implementation Graph
+ (NSUInteger)alive { return alive; } - (instancetype)init { if ((self = [super init])) { _nodes = [NSMutableDictionary dictionary]; ++alive; } return self; } - (void)dealloc { --alive; }
- (Node *)objectForKeyedSubscript:(NSString *)n { Node *x = _nodes[n]; if (!x) _nodes[n] = x = [[Node alloc] initWithName:n graph:self]; return x; }
- (Edge *)connect:(NSString *)a to:(NSString *)b weight:(double)w { Edge *e = [Edge new]; e.from = self[a]; e.to = self[b]; e.weight = w; [self[a]->_out addObject:e]; return e; }
- (void)eachNode:(void (^)(Node *, BOOL *))f { BOOL stop = NO; for (NSString *k in [_nodes.allKeys sortedArrayUsingSelector:@selector(localizedStandardCompare:)]) { f(_nodes[k], &stop); if (stop) break; } }
- (GraphSummary)summary { __block GraphSummary s = { 0 }; [self eachNode:^(Node *n, BOOL *stop) { s = GraphSummaryAdd(s, (GraphSummary){ .nodes = 1, .edges = n->_out.count, .total = [[n->_out valueForKeyPath:@"@sum.weight"] doubleValue] }); }]; return s; }
@end
