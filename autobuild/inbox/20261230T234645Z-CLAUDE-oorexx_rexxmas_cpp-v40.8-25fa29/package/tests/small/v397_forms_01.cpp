int main(){ int x = 1; auto rw = std::ref(x); rw.get()++; std::cout << x; int y = 2; auto cr = std::cref(y); std::cout << cr + 1 << cr.get() << (rw < cr) << rw * 3; return 0; }
