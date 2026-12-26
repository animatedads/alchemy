int main() { int x=5; int *a[2]={&x,0}; return *a[0]+(a[1]==0); }
