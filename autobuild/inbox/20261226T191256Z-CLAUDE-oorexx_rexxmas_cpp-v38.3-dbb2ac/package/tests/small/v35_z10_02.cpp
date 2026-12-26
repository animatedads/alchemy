 template<class T> using W=std::vector<T>;
int main(){ std::cout<<W<double>(4).size()<<W<int>{1,2}.size(); W<int> a{1}; std::cout<<a.size(); return 0; }
