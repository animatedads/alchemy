 #include <future>
int main(){ auto f = std::async(std::launch::deferred, []{ return std::string("hi"); }); std::string s = f.get(); std::cout << s << s.size() << '\n'; return 0; }
