 
int main(){ auto t=std::make_tuple(1,'a',2.5); auto [x,y,z]=t; std::get<0>(t)=5; std::cout<<x<<y<<z<<std::get<int>(t); int q; double w; std::tie(q,std::ignore,w)=t; std::cout<<q<<w<<(t<std::make_tuple(6,'a',1.0)); auto u=std::tuple_cat(t,std::make_pair(8,9)); std::cout<<std::get<4>(u); return 0; }
