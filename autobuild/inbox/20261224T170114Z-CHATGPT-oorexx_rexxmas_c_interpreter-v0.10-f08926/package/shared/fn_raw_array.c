int f(void){return 7;}int g(void){return 9;}int main(){int (*p[2])(void)={f,g};return p[0]()+p[1]();}
