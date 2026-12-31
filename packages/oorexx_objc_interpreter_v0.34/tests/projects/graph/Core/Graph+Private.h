#import "Graph.h"
@interface Node () { @package NSMutableArray<Edge *> *_out; NSInteger _mark; } - (instancetype)initWithName:(NSString *)n graph:(Graph *)g NS_DESIGNATED_INITIALIZER; - (instancetype)init NS_UNAVAILABLE; @end
@interface Graph () @property (nonatomic, strong) NSMutableDictionary<NSString *, Node *> *nodes; @end
