 #include <future>
int main(){ std::promise<std::string> p; std::shared_future<std::string> s(p.get_future()); p.set_value("v"); auto c = s; std::cout << s.get() << c.get().size() << '\n'; return 0; }
