// expect OUT_OF_BOUNDS 5
#import <Foundation/Foundation.h>
static int c(const void*a,const void*b){ return *(int*)a-*(int*)b; }
int main(){ int a[3]={1,2,3},k=2;
bsearch(&k,a,4,sizeof(int),c); return 0; }
