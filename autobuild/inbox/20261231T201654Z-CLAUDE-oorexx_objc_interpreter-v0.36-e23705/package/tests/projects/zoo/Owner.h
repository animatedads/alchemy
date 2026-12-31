#ifndef OWNER_H
#define OWNER_H
#import "Animal.h"
@interface Owner : NSObject
@property (nonatomic, readonly) NSArray<Animal *> *pets;
- (void)adopt:(Animal *)a;
@end
#endif
