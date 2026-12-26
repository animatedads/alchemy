int main(){ std::tuple<int,std::string,double> u{1,"b",2.5}; auto& [a,b,c]=u; a=7; b+="z"; std::cout<<std::get<0>(u)<<std::get<1>(u)<<c; }
