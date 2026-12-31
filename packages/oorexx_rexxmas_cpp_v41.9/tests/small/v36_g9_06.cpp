 std::string_view trim(std::string_view s){ auto b=s.find_first_not_of(' '); if(b==s.npos) return {}; auto e=s.find_last_not_of(' '); return s.substr(b,e-b+1); } std::string up(std::string_view s){ std::string r; for(char c:s) r+=std::toupper(c); return r; }
int main(){ std::cout<<trim("  hi ")<<'|'<<trim("   ").size()<<up("abc"); return 0; }
