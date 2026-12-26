 template<class T> using Ptr=std::unique_ptr<T>; template<class T> using Cb=std::function<T(T)>; namespace a{ template<class T> using V=std::vector<T>; V<int> k; }
int main(){ Ptr<int> p=std::make_unique<int>(3); std::cout<<*p; Cb<int> c=[](int x){ return x+1; }; std::cout<<c(2); a::V<int> v{1,2}; std::cout<<v.size(); return 0; }
