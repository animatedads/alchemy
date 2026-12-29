 
int main(){ int x=1; int* p=std::addressof(x); *p=4; std::cout<<x; std::vector<std::string> v{"a","b"}; std::allocator<std::string> al; auto* q=al.allocate(3); auto* e=std::uninitialized_copy(v.begin(),v.end(),q); std::construct_at(e,3,'z'); std::cout<<q[0]<<q[1]<<q[2]<<(e-q); std::destroy_n(q,3); al.deallocate(q,3); return 0; }
