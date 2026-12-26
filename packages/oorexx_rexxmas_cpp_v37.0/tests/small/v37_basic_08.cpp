 int f(int x){ return x * 2; } int g1 = f(1); int g2 = g1 + 1; const int g3 = g2 * 2; struct S{ int v; S():v(g3 + 1){} } s; int arr[] = {g1, g2}; const char* p = "z"; 
int main(){ std::cout<<g1<<g2<<g3<<s.v<<arr[1]<<p; return 0; }
