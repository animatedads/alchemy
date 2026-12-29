 
int main(){ try{ try{ throw 5; } catch(...){ std::throw_with_nested(std::runtime_error("o")); } } catch(const std::exception& e){ std::cout<<e.what(); try{ std::rethrow_if_nested(e); } catch(int k){ std::cout<<k; } } try{ std::rethrow_if_nested(std::runtime_error("x")); std::cout<<"no"; } catch(...){ std::cout<<"yes"; } return 0; }
