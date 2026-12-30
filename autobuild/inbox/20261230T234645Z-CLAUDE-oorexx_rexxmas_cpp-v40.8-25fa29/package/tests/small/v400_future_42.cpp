 #include <future>
int main(){ auto f = std::async(std::launch::deferred, []{ return 1; }); std::cout << (f.wait_for(std::chrono::seconds(0)) == std::future_status::deferred) << (f.wait_for(std::chrono::milliseconds(1)) == std::future_status::ready); f.wait(); std::cout << (f.wait_for(std::chrono::seconds(0)) == std::future_status::ready) << '\n'; return 0; }
