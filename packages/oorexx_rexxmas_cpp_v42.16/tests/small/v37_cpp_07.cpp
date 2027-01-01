 #if __has_include(<optional>) && !__has_include(<nosuch>) && __has_cpp_attribute(nodiscard) && defined __cplusplus
#define H 1
#else
#define H 0
#endif
int main(){ std::cout<<H<<__STDC_HOSTED__<<(__cpp_concepts>0)<<(__cpp_lib_span>0)<<__GNUC__<<__CHAR_BIT__<<__SIZEOF_LONG__; return 0; }
