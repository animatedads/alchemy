 
int main(){ std::vector<int> v{1,2,3,4}; std::cout<<std::partition_point(v.begin(),v.end(),[](int x){return x<3;})-v.begin()<<std::is_partitioned(v.begin(),v.end(),[](int x){return x<3;}); return 0; }
