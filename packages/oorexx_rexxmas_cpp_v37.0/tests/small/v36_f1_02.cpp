 
int main(){ std::string s="hello"; auto it=s.begin(); it[1]='a'; std::cout<<s<<it[4]; std::deque<int> d{1,2,3}; std::cout<<d.begin()[2]; return 0; }
