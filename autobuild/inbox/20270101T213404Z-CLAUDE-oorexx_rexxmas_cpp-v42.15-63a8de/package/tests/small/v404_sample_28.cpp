 #include <exception>
int main(){ try { try { throw std::out_of_range("inner"); } catch (const std::exception& e) { std::throw_with_nested(std::runtime_error("outer")); } } catch (const std::runtime_error& e) { std::cout << e.what(); try { std::rethrow_if_nested(e); } catch (const std::out_of_range& i) { std::cout << i.what() << '\n'; } } return 0; }
