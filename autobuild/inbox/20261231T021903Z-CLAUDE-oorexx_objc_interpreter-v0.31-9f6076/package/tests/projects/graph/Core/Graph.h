#pragma once
#import <Foundation/Foundation.h>
#ifdef __cplusplus
#error "no C++ here"
#endif
@class Edge, Graph;
typedef double (^Weigher)(Edge *e);
typedef struct { NSUInteger nodes, edges; double total; } GraphSummary;
NS_INLINE GraphSummary GraphSummaryAdd(GraphSummary a, GraphSummary b) { return (GraphSummary){ a.nodes + b.nodes, a.edges + b.edges, a.total + b.total }; }
@interface Node : NSObject <NSCopying, NSSecureCoding>
@property (nonatomic, copy, readonly) NSString *name;
@property (nonatomic, readonly, weak) Graph *graph;
@property (nonatomic, readonly) NSArray<Edge *> *edges;
@end
@interface Edge : NSObject @property (nonatomic, readonly, unsafe_unretained) Node *from, *to; @property (nonatomic) double weight; @end
@interface Graph : NSObject
@property (class, nonatomic, readonly) NSUInteger alive;
@property (nonatomic, readonly) GraphSummary summary;
- (Node *)objectForKeyedSubscript:(NSString *)name;
- (Edge *)connect:(NSString *)a to:(NSString *)b weight:(double)w;
- (void)eachNode:(void (NS_NOESCAPE ^)(Node *n, BOOL *stop))f;
@end
