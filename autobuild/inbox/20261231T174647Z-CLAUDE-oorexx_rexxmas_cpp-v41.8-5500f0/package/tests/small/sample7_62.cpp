int main(){ char* a = nullptr; const char* c; c = a ? a : "(gone)"; std::cout << c; return 0; }
