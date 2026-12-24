typedef int (*Op)(int);int a(int x){return x*2;}Op get(void){return a;}int main(){return get()(9);}
