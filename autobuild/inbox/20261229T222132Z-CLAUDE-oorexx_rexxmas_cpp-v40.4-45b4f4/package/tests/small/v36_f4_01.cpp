 
int main(){ std::vector<int> v{1,2,3,4}; std::cout<<std::erase_if(v,[](int x){return x%2;})<<v.size(); return 0; }
