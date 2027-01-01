 struct O:std::enable_shared_from_this<O>{ int n=0; void w(std::vector<std::weak_ptr<O>>& v){ v.push_back(weak_from_this()); } };
int main(){ auto a=std::make_shared<O>(); std::vector<std::weak_ptr<O>> v; v.push_back(a->weak_from_this()); std::cout<<v[0].use_count(); a->w(v); std::cout<<v.size(); return 0; }
