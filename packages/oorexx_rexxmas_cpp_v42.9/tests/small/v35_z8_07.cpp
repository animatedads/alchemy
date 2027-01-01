 struct F{ int v; struct Inner{ int k; }; }; 
int main(){ std::cout<<F::Inner{3}.k<<F::Inner(4).k; F::Inner q{5}; std::cout<<q.k; return 0; }
