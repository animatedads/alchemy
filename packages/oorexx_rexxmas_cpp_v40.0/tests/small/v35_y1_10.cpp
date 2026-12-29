int main(){ bool b=[]{return true;}(); std::cout<<b; std::vector<int> v; v.push_back(1); auto last=std::move(v.back()); v.pop_back(); std::cout<<last; return 0; }
