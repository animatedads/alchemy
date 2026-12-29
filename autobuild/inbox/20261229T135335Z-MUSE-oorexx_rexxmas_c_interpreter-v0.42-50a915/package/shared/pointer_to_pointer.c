int main() { int a=1; int b=9; int *p=&a; int **q=&p; *q=&b; return **q; }
