 
int main(){ std::vector<int> v{4,5,6,7}; auto it=v.begin()+1; std::cout<<it[0]<<it[2]<<it[-1]; it[1]=9; std::cout<<v[2]; const auto& c=v; std::cout<<c.begin()[3]; v.end()[-1]=3; std::cout<<v.back(); return 0; }
