 template<class T> using W=std::map<std::string,T>;
int main(){ W<int> a{{"a",1}}; std::cout<<a.size(); return 0; }
