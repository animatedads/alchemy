 
int main(){ std::cout<<(std::string_view("ab")<"ac")<<(std::string_view("ab")=="ab")<<std::string("ab").compare(std::string_view("ab")); std::string s="x"; s+=std::string_view("yz"); s.append(std::string_view("w")); std::cout<<s<<std::string(std::string_view("q"))+"1"; return 0; }
