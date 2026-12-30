 struct E:std::runtime_error{ using std::runtime_error::runtime_error; }; struct O:E{ int k; explicit O(int b):E("o"+std::to_string(b)),k(b){} };
int main(){ try{ throw E("a"); } catch(const E& e){ std::cout<<e.what(); } try{ throw O(3); } catch(const E& e){ std::cout<<e.what(); } return 0; }
