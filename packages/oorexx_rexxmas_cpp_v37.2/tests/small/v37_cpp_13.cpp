 #include <cinttypes>
int main(){ int x = INT64_C(5) + UINT32_C(7); std::printf("%" PRId64 " %" PRIu32 "\n", (int64_t)x, (uint32_t)3); std::cout<<__COUNTER__<<__COUNTER__<<__INCLUDE_LEVEL__; return 0; }
