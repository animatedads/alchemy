 template<class T,class C=std::deque<T>> class Q{ C c; public: using size_type=typename C::size_type; template<class U=T> void push(U&& u){c.emplace_back(std::forward<U>(u));} size_type size()const noexcept{return c.size();} };
int main(){ Q<int> q; q.push(3); q.push(4); std::cout<<q.size(); return 0; }
