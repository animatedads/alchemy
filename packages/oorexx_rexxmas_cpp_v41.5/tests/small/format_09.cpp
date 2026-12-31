 #include <format>
int main(){ std::string s = std::format("{:03}:{:02}:{:02}", 1, 2, 3); std::string t = std::format("{:6.2f}%", 45.678); std::string_view sv = "view"; const char* c = "cstr"; std::cout << s << t << std::format("{}{}{}", sv, c, std::string("str")) << std::format("{:5}|{:<3}|{:>3}", sv, c, 'q') << std::formatted_size("{:5}", 1) << '\n'; return 0; }
