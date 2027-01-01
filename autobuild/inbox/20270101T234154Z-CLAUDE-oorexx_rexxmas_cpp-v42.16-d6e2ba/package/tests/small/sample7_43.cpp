int main(){ std::string s; for (int i = 0; i < 3; ++i) { s += 'a'; std::printf("%s;", s.data()); } s.clear(); std::cout << s.c_str() << s.size(); return 0; }
