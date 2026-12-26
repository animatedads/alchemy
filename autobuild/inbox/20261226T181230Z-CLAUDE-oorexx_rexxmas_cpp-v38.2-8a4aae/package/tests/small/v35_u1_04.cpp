int main(){ std::ofstream out("toys.txt"); out<<"train"; out.close(); std::cout<<std::filesystem::exists("toys.txt")<<" "; return 0; }
