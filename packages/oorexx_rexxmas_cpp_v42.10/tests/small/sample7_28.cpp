int main(){ auto a = std::this_thread::get_id(), b = a; std::cout << (a == b); return 0; }
