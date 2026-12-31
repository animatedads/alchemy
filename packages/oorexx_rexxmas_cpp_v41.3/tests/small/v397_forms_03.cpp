int main(){ int x = 3; auto rw = std::ref(x); std::cout << rw << ' ' << std::cref(x) << ' ' << std::ref(x).get(); int& z = rw; z = 6; std::cout << x; int c = rw; c = 0; std::cout << x; return 0; }
