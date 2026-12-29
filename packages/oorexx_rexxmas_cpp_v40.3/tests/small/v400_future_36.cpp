 #include <future>
int main(){ std::packaged_task<void()> t([]{ std::cout << "run "; }); auto f = t.get_future(); std::cout << "before "; t(); f.get(); std::cout << "after\n"; return 0; }
