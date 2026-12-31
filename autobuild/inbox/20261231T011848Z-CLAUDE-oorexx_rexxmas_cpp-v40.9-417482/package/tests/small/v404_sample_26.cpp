 #include <memory>
int main(){ std::unique_ptr<int[]> a(new int[3]{1,2,3}); std::shared_ptr<int> s = std::make_shared<int>(5); std::weak_ptr<int> w = s; { auto l = w.lock(); std::cout << *l << s.use_count(); } s.reset(); std::cout << w.expired() << a[2] << '\n'; return 0; }
