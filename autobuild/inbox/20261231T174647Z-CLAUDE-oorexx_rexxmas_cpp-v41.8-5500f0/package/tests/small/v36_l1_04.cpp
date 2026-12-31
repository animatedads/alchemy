 
int main(){ std::vector<int> v; std::cout<<std::reduce(v.begin(),v.end())<<std::accumulate(v.begin(),v.end(),3); std::vector<double> w; std::cout<<std::reduce(w.begin(),w.end())+0.5; return 0; }
