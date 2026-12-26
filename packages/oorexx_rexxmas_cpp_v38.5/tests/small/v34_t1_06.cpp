 struct E{std::string n;int a;}; std::vector<E> v{{"Ann",4},{"Cy",3}};
int main(){ std::cout<<std::ranges::max_element(v,{},&E::a)->n; std::ranges::sort(v,{},&E::a); std::cout<<v[0].n; return 0; }
