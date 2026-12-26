 struct E{std::string n;int a;}; std::vector<E> v{{"Ann",4},{"Cy",3}};
int main(){ std::cout<<std::ranges::count_if(v,[](auto& e){return e.a<4;}); return 0; }
