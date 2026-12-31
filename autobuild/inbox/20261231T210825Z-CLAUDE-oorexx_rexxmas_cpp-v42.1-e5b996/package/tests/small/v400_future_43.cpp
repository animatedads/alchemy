 #include <future>
int main(){ std::promise<int> p; auto f = p.get_future(); p.set_value(1); auto st = f.wait_for(std::chrono::seconds(1)); if (st == std::future_status::ready) std::cout << "ready"; switch (st) { case std::future_status::timeout: std::cout << "t"; break; default: std::cout << "d"; } std::cout << '\n'; return 0; }
