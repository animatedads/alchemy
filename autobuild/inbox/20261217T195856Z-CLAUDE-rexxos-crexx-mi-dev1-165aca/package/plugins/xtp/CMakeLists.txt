# xtp -- cREXX provider for XTP sessions over the unchanged XTP dev38 C++ core (rexxos_crexx_mi).
# XTP_ROOT: a built private copy of packages/oorexx_xtp_v0.1-dev38 (lib/libxtp.a, include/) with the operational
# planner built with it.  XTP_PLANNER_LIB: that planner's liboperational_planner.a (build.sh finds it; default
# XTP_ROOT/build/planner/lib, XTP's own Makefile layout).
# Architecture: Tom Dyer.  Coding: Claude (Opus 5.5), 17 Dec 2026.
cmake_minimum_required(VERSION 3.24)
project(xtp_crexx_plugin C CXX)
set(CMAKE_CXX_STANDARD 17)
if(NOT XTP_ROOT)
  set(XTP_ROOT $ENV{XTP_ROOT})
endif()
if(NOT XTP_ROOT)
  message(STATUS "xtp plugin: XTP_ROOT not set; skipped")
  return()
endif()
if(NOT XTP_PLANNER_LIB)
  set(XTP_PLANNER_LIB ${XTP_ROOT}/build/planner/lib/liboperational_planner.a)
endif()
find_package(OpenSSL REQUIRED COMPONENTS Crypto)
find_package(Threads REQUIRED)
include(${CMAKE_SOURCE_DIR}/rxpa/RXPluginFunction.cmake)
add_dynamic_plugin_target(_xtp xtp_crexx_native.cpp)
target_include_directories(_xtp PRIVATE ${XTP_ROOT}/include)
target_compile_options(_xtp PRIVATE -Wno-effc++ -Wno-conversion -Wno-sign-conversion -Wno-pedantic)
target_link_libraries(_xtp PRIVATE ${XTP_ROOT}/lib/libxtp.a ${XTP_PLANNER_LIB} OpenSSL::Crypto Threads::Threads)
