#include <Foundation/Foundation.h>
@protocol Q <NSObject> - (int)q; @end
enum { K1 = 3, K2 }; enum way2 { W1, W2 }; union u { int i; float f; }; static inline int twice(int x) { return 2 * x; } static const int lim = 4;
@interface A : NSObject <Q> { @public int n; union u v; } @property (copy) NSString *t; - (int)go:(enum way2)w; @end
@interface A (More) - (int)more; @end
extern NSString *const Title; typedef int (^Fn)(int); struct node { struct node *next; int v; };
