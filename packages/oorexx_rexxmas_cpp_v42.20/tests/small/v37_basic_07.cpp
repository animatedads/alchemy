 int counter(){ static int c = 10; return c++; } struct S{ static int n; static int next(){ static int k = 0; return ++k + n; } }; int S::n = 5;
int main(){ std::cout<<counter()<<counter()<<counter()<<S::n<<S::next()<<S::next(); return 0; }
