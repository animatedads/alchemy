#import "../Core/Graph.h"
NS_ENUM(NSInteger) { PathsErrorNoRoute = 404 };
extern NSErrorDomain const PathsErrorDomain;
@interface Graph (Paths)
- (nullable NSArray<Node *> *)routeFrom:(NSString *)a to:(NSString *)b by:(nullable Weigher)w cost:(double *)c error:(NSError **)e;
- (NSArray<NSArray<Node *> *> *)components; - (nullable NSArray<Node *> *)order;
@end
