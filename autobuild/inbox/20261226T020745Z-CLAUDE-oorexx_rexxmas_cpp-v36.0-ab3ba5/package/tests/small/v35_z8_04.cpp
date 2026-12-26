 using V=std::vector<int>; using S=std::string; using M=std::map<std::string,std::vector<int>>; template<class T> using W=std::vector<T>; using U=W<double>; int f(const V& v){ return v[0]+v.size(); }
int main(){ std::cout<<V(3,7)[1]<<S("ab").size()<<V{4,5}.size()<<M().size(); std::cout<<f(V(2,1))<<U(4).size(); return 0; }
