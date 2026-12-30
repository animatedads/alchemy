 struct F{ int v; struct Inner{ int k; Inner(int x):k(x){} int g(){ return k+1; } }; }; 
int main(){ std::cout<<F::Inner(4).k<<F::Inner(4).g(); return 0; }
