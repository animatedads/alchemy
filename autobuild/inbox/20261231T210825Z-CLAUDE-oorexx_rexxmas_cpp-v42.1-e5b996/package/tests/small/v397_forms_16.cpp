int main(){ std::vector<int> v{1,2,3}; auto r = std::make_reverse_iterator(v.end()); std::cout << *r << *(r+1); return 0; }
