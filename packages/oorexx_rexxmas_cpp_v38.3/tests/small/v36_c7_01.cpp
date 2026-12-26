int main(){ std::tuple<int,std::string> t{1,"q"}; auto [a,b]=t; a=9; b+="z"; std::cout<<std::get<0>(t)<<std::get<1>(t)<<a<<b; return 0; }
