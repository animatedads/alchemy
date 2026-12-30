int main(){ std::vector<int> a{1,2,3}, b(3); auto r = std::ranges::copy_if(a, b.begin(), [](int x){ return x > 1; }); std::cout << (r.out - b.begin()) << b[0] << (r.in == a.end()); return 0; }
