 
int main(){ std::vector<int> n{1}; auto s=[&](int k){ return k?n[0]:0; }; std::cout<<s(1)<<(n.size()?1:0); return 0; }
