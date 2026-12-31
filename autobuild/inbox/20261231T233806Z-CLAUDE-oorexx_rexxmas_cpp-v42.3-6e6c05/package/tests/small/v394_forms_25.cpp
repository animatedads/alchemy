int main(){ std::string s = "hello world"; char buf[6] = {}; auto n = s.copy(buf, 5, 6); std::cout << n << buf; char b2[4] = {}; std::cout << s.copy(b2, 3) << b2; return 0; }
