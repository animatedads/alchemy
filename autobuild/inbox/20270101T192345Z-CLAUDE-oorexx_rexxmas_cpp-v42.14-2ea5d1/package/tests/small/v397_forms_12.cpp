int main(){ std::istringstream i2("1 2 3"); std::cout << std::accumulate(std::istream_iterator<int>(i2), std::istream_iterator<int>(), 0) << i2.eof() << i2.fail(); return 0; }
