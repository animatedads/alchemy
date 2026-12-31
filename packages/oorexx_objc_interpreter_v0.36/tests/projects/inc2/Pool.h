#ifndef POOL_H
#define POOL_H
#import <Foundation/Foundation.h>
#include <stdlib.h>
@protocol Sized; @class Pool;
@protocol Sized <NSObject> - (double)size; @end
@interface Pool : NSObject <Sized> { @public int members; } - (void)add:(id<Sized>)x; @end
@interface NSNumber (Sized) <Sized> @end
double mean(const double *, int);
#endif
