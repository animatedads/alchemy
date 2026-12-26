 class V{ enum K{I,F} k; union{int i; float f;}; friend int main(); public: V(int a):k(I){i=a;} V(double a):k(F){f=a;} double get()const{return k==I?i:f;} };
int main(){ V v(3); std::cout<<v.get(); V w(2.5); std::cout<<w.get(); V x=w; x.f=1; std::cout<<x.get()<<w.get(); return 0; }
