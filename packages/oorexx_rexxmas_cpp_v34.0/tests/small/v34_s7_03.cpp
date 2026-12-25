int main(){ auto t=std::make_tuple(1,std::string("z"),2.5); std::cout<<std::get<1>(t)<<std::tuple_size<decltype(t)>::value; return 0; }
