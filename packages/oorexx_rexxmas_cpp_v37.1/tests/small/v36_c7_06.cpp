int main(){ std::pair<int,int> p{1,2}; auto&& [g,h]=p; g=9; std::cout<<p.first; return 0; }
