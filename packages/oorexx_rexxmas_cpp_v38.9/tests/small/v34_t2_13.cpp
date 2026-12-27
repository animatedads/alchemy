int main(){ std::vector<int> v{1,2,3}; std::vector<int> w(3); memcpy(w.data(),v.data(),v.size()*sizeof(int)); std::cout<<w[2]; return 0; }
