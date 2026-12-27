 struct G{ int k; ~G(){ std::cout<<'g'<<k; } }; void g(int n){ G x{n}; if(n==0) throw std::invalid_argument("zero"); try{ g(n-1); } catch(std::logic_error&){ if(n==2) throw 7; throw; } }
int main(){ try{ g(2); } catch(const std::exception& e){ std::cout<<e.what(); } catch(int i){ std::cout<<i; } try{ g(0); } catch(const std::exception& e){ std::cout<<e.what(); } return 0; }
