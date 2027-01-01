int main(){ char* a = nullptr; const char* c = a ? a : "(gone)"; std::cout << c; return 0; }
