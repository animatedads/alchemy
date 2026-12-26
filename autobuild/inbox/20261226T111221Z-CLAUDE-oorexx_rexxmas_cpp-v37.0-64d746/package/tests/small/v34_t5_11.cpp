 struct E{int id;std::string n;};
int main(){ std::vector<E> v{{1,"x"},{0,"y"}}; auto it=std::ranges::find_if(v,[](int i){return i==0;},&E::id); std::cout<<it->n; std::ranges::for_each(v,[](const std::string& s){std::cout<<s;},&E::n); std::cout<<std::ranges::max(v,{},&E::id).n<<std::ranges::all_of(v,[](int x){return x>=0;},&E::id); return 0; }
