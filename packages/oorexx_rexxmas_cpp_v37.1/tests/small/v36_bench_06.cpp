int next(int x){ return x+1; } int g=4; namespace n{ int g=5; int next(int){ return 9; } int f(){ return ::next(1)+::g+next(0); } } int main(){ std::cout<<n::f()<<::next(3); }
