int odd(int n);int even(int n){return n==0?1:odd(n-1);}int odd(int n){return n==0?0:even(n-1);}int main(){return even(100)*10+odd(7);}
