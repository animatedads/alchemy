 #include <future>
int main(){ std::promise<std::string> p; auto f = p.get_future(); p.set_value("hi"); std::string s = f.get(); std::promise<void> q; auto g = q.get_future(); q.set_value(); g.get(); std::cout << s << '\n'; return 0; }
