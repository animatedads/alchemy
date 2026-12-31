 template<class T,class... U> constexpr bool a=(std::is_same_v<T,U>||...);
int main(){ std::cout<<a<int,char,int>; return 0; }
