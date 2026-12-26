 using Clock=std::chrono::high_resolution_clock;
int main(){ auto start=Clock::now(); std::this_thread::sleep_for(std::chrono::milliseconds(20)); auto el=Clock::now()-start; std::cout<<(el>=std::chrono::milliseconds(20))<<(std::chrono::duration<double>(el).count()<5.0); return 0; }
