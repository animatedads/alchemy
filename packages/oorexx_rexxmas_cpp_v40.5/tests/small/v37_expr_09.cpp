 
int main(){ int x = 1, y = 2; auto a = [x, &y](int z){ y += z; return x + y; }; auto b = [=]{ return x + y; }; auto c = [&]{ x = 10; }; auto d = [x]() mutable { return ++x; }; auto e = [k = x * 2, &r = y]{ r++; return k; }; std::cout<<a(1)<<b()<<d()<<d()<<e(); c(); std::cout<<x<<y<<b(); return 0; }
