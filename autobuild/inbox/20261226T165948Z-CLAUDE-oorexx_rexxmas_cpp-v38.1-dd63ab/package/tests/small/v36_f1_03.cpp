 
int main(){ std::vector<int> v{4,5,6,7}; auto r=v.rbegin(); std::cout<<r[0]<<r[1]; std::vector<std::string> w{"ab","c"}; std::cout<<w.begin()[0].size()<<w.begin()[1][0]; return 0; }
