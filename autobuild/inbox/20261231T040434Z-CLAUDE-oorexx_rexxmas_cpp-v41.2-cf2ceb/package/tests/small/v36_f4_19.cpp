 
int main(){ std::vector<int> v{1,2,3,4}; std::shift_left(v.begin(),v.end(),1); std::cout<<v[0]<<v[2]; std::vector<int> w{1,2,3,4}; std::shift_right(w.begin(),w.end(),1); std::cout<<w[1]<<w[3]; return 0; }
