 struct W{int get(){return 1;} int get()const{return 2;}}; void use(W& w){std::cout<<w.get();} void use(const W& w){std::cout<<w.get();}
int main(){ W w; std::cout<<w.get()<<std::as_const(w).get(); const W& r=w; use(r); use(w); return 0; }
