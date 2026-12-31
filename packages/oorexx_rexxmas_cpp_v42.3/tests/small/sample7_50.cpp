int main(){ std::thread::id a = std::this_thread::get_id(); std::thread::id b; std::cout << (a != b); return 0; }
