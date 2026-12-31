 int add(int a, int b) { return a + b; }
int main(){ std::packaged_task<int(int,int)> t(add); std::future<int> f = t.get_future(); std::thread th(std::move(t), 2, 3); th.join(); std::cout << f.get() << '\n'; return 0; }
