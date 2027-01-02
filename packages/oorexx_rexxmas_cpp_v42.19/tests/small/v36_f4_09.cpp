 
int main(){ std::vector<int> v{1,2,3,2,3},w{2,3}; std::cout<<std::search(v.begin(),v.end(),w.begin(),w.end())-v.begin()<<std::find_end(v.begin(),v.end(),w.begin(),w.end())-v.begin()<<std::find_first_of(v.begin(),v.end(),w.begin(),w.end())-v.begin(); return 0; }
