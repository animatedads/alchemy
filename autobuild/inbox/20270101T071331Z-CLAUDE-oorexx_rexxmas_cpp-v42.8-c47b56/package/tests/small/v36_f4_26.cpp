 
int main(){ std::vector<int> v{1,2,3},w{4,5,6}; std::cout<<std::inner_product(v.begin(),v.end(),w.begin(),0)<<std::transform_reduce(v.begin(),v.end(),w.begin(),0)<<std::transform_reduce(v.begin(),v.end(),0,std::plus<>(),[](int x){return x*x;})<<std::reduce(v.begin(),v.end())<<std::reduce(v.begin(),v.end(),10); return 0; }
