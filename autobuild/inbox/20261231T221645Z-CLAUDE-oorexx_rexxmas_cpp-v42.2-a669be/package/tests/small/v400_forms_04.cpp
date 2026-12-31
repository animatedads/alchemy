 #include <functional>
int main(){ std::function<int(int)> f = std::bind_front(std::plus<int>(), 10); std::vector<int> v{1,2,3}; std::transform(v.begin(), v.end(), v.begin(), std::bind_front(std::multiplies<>(), 3)); std::cout << f(5) << v[0] << v[2] << '\n'; return 0; }
