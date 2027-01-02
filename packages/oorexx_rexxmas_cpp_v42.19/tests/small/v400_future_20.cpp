 #include <future>
int main(){ struct W { W() { std::cout << "c"; } W(const W&) { std::cout << "C"; } W(W&&) noexcept { std::cout << "M"; } ~W() { std::cout << "d"; } }; { auto f = std::async(std::launch::deferred, []{ return 5; }); std::cout << "x"; } std::cout << "y\n"; return 0; }
