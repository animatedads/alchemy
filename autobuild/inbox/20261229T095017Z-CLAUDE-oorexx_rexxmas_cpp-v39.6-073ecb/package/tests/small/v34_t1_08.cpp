 struct E{std::string n;int a;}; std::vector<E> v{{"Ann",4},{"Cy",3}};
int main(){ for(auto s:v|std::views::filter([](const E& e){return e.a>3;})|std::views::transform([](const E& e){return e.n+"!";})) std::cout<<s; return 0; }
