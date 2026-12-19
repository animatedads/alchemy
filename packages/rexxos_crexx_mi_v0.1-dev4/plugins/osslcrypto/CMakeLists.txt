# osslcrypto -- cREXX provider over OpenSSL for the cREXX MI runner (rexxos_crexx_mi).
# Architecture: Tom Dyer.  Coding: Claude (Opus 5.5), 17 Dec 2026.
cmake_minimum_required(VERSION 3.24)
project(osslcrypto_plugin C)
set(CMAKE_C_STANDARD 99)
find_package(OpenSSL REQUIRED COMPONENTS Crypto)
include(${CMAKE_SOURCE_DIR}/rxpa/RXPluginFunction.cmake)
add_dynamic_plugin_target(_osslcrypto osslcrypto.c)
target_link_libraries(_osslcrypto PRIVATE OpenSSL::Crypto)
