 
int main(){ std::vector<int> a{1,2},b{3,4}; std::swap_ranges(a.begin(),a.end(),b.begin()); std::cout<<a[0]<<b[1]; std::vector<int> s{4,1,3}; std::partial_sort_copy(s.begin(),s.end(),a.begin(),a.end()); std::cout<<a[0]<<a[1]; return 0; }
