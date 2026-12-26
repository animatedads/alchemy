int main(){ std::tuple<int,double> t{1,2.5}; auto& [x,y]=t; x=5; std::cout<<std::get<0>(t)<<y; return 0; }
