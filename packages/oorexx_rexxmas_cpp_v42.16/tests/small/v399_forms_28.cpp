int main(){ std::function<int(int,int)> f = [](int a, int b){ return a * b; }; std::cout << f(2, 3) << bool(f); return 0; }
