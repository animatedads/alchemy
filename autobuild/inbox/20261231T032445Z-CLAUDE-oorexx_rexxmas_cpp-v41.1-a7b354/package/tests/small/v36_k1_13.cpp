 struct T{ int k; T():k(3){} };
int main(){ int* a=new int[3](); std::cout<<a[2]; int* b=new int(); std::cout<<*b; int* c=new int[2]{5}; std::cout<<c[1]; delete[] a; delete b; delete[] c; T* t=new T[2](); std::cout<<t[1].k; delete[] t; return 0; }
