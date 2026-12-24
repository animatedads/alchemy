struct Handler{int (*call)(int);};int a(int x){return x*2;}int main(){struct Handler h;h.call=a;return h.call(6);}
