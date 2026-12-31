#include "Pool.h"
#include "plain.h"
int main(void) { @autoreleasepool { pt_t z = { 3, UP }; add(z); printf("%d ", add(z)); Pool *p = [Pool new], *q = [Pool new]; [q add:@1.5]; [p add:@2]; [p add:q]; double d[] = { 1, 2, 6 }; printf("%g %d %g\n", p.size, p->members, mean(d, 3)); } return 0; }
