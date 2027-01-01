int main(){ std::thread::id a = std::this_thread::get_id(); std::cout << (a == a); return 0; }
