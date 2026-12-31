 std::string thrower(){ throw 1; return "a"; } double outer(){ try{ thrower(); }catch(int){} return 3/2; } struct Q{ std::vector<int> v; }; Q th2(){ throw 2; } std::vector<int> outer2(){ try{ th2(); }catch(int){} return {1,2}; }
int main(){ std::cout<<outer()<<outer2().size(); return 0; }
