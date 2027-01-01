int main(){ std::function<int(int,int)> f = [](int a, int b){ return a * b; }; f = nullptr; std::cout << bool(f) << (f == nullptr) << !f; return 0; }
