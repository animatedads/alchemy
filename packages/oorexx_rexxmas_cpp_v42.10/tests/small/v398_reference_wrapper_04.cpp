int main(){ int x = 1; std::reference_wrapper<int> r(x); x = 4; std::cout << r << (r + 1); int& z = r; z = 6; std::cout << x; return 0; }
