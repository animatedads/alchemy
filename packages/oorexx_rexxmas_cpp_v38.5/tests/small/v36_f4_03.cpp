 
int main(){ std::map<int,int> m{{1,2},{2,3}}; std::cout<<std::erase_if(m,[](const auto& p){return p.first==1;})<<m.size(); return 0; }
