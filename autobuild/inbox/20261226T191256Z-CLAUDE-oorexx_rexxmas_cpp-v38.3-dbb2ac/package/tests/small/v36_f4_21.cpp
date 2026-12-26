 
int main(){ std::vector<int> v{1,2,3},w{3,2,1}; std::cout<<std::is_permutation(v.begin(),v.end(),w.begin())<<std::includes(v.begin(),v.end(),v.begin(),v.begin()+2); return 0; }
