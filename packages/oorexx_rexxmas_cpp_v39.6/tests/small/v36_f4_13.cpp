 
int main(){ std::vector<int> v{1,2,3,4},a,b; std::partition_copy(v.begin(),v.end(),std::back_inserter(a),std::back_inserter(b),[](int x){return x>2;}); std::cout<<a.size()<<b[0]; return 0; }
