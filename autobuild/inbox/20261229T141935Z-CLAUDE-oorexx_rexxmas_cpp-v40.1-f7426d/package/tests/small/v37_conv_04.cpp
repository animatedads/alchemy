 int f(int x){ return x + 1; }
int main(){ int a[3] = {1,2,3}; int* p = a; const int* cp = p; void* vp = p; int* back = static_cast<int*>(vp); int (*fp)(int) = f; int (&fr)(int) = f; std::cout<<*p<<*cp<<*back<<fp(1)<<fr(2)<<(*f)(3)<<(&f == fp)<<(p == a)<<(vp == a); return 0; }
