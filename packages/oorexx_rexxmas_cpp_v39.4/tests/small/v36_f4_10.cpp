 
int main(){ std::vector<int> v{1,2,2,4}; std::cout<<std::adjacent_find(v.begin(),v.end())-v.begin()<<std::is_sorted(v.begin(),v.end())<<std::is_sorted_until(v.begin(),v.end())-v.begin(); return 0; }
