 template<class T> class Q{ std::vector<T> c; public: template<class U=T> std::enable_if_t<std::is_convertible_v<U,T>> push(U&& u){c.emplace_back(std::forward<U>(u));} T pop(){T t=std::move(c.back()); c.pop_back(); return t;} };
int main(){ Q<int> q; q.push(3); std::cout<<q.pop(); return 0; }
