 struct V{int k; union{int i; double d;};};
int main(){ V v; v.k=1; v.d=1.5; std::cout<<v.d; v.i=3; std::cout<<v.i<<sizeof(V); return 0; }
