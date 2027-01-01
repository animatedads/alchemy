 #include <future>
int main(){ auto f = std::async(std::launch::deferred, []{ return std::vector<int>{1,2,3}; }); auto v = f.get(); std::cout << v.size() << v[2] << '\n'; return 0; }
