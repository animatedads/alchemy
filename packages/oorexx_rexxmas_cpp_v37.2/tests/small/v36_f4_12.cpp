 
int main(){ std::vector<int> v{1,2,3},w{1,2,4}; auto p=std::mismatch(v.begin(),v.end(),w.begin()); std::cout<<*p.first<<*p.second<<std::equal(v.begin(),v.end(),w.begin())<<std::lexicographical_compare(v.begin(),v.end(),w.begin(),w.end()); return 0; }
