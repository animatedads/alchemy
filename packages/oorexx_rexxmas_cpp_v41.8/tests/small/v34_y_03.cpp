struct V{ int d[2]; int* begin(){ return &d[0]; } };
int main(){ V a; int* p=a.begin(); a.d[0]=7; std::cout<<*p<<(p==a.d); return 0; }
