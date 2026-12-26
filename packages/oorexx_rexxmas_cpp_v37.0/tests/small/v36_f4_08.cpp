 
int main(){ std::vector<int> v{1,2,2,2}; std::cout<<std::search_n(v.begin(),v.end(),2,2)-v.begin(); return 0; }
