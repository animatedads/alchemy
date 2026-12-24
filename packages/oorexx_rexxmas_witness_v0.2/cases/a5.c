int f(void){ return 3; } int main(){ int (*p[2])(void) = {f,f}; char s[]="abc"; s[1]=0; union U{int i; char c;}; return p[1]()+(int)sizeof(s); }
