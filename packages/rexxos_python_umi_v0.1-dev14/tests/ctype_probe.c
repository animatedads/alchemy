#include <ctype.h>
#include <stdio.h>
#include <locale.h>
extern const unsigned short **umi___ctype_b_loc(void);
extern const int **umi___ctype_tolower_loc(void),**umi___ctype_toupper_loc(void);
int main(void){
    if(!setlocale(LC_ALL,"C"))return 2;
    for(int c=-128;c<=255;c++){
        unsigned a=(*__ctype_b_loc())[c],b=(*umi___ctype_b_loc())[c];
        int l=(*__ctype_tolower_loc())[c],m=(*umi___ctype_tolower_loc())[c];
        int u=(*__ctype_toupper_loc())[c],v=(*umi___ctype_toupper_loc())[c];
        if(a!=b||l!=m||u!=v){fprintf(stderr,"%d: class %04x/%04x lower %d/%d upper %d/%d\n",c,a,b,l,m,u,v);return 1;}
    }
    puts("PASS 1152 exact GNU C-locale classification and case-table entries");
    return 0;
}
