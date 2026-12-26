int add(int x){return x+1;} int main(){int (*f)(int)=&add;return (*f)(4);}
