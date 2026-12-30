#include <stdio.h>
unsigned long shared_counter;
unsigned long umi_incompatible(unsigned long n){puts("not a ROM1 module");shared_counter+=n;return shared_counter;}
