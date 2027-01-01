 #include <future>
int main(){ int n = 0; { auto f = std::async(std::launch::async, [&n]{ n = 5; }); } std::cout << n << '\n'; return 0; }
