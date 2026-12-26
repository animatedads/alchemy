int f(){static int i;return ++i;} int main(){return f()+f();}
