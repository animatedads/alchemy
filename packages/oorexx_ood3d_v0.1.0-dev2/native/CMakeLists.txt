# ood3dqt: ood3d's Linux host for ooDialog's Qt6 renderer (oodqt).
# Architecture: Tom Dyer.  Code: Claude (Opus 5.5).
# Copyright Tom Dyer, Alchemy Project, Rasen Falcon 2026.  CPL 1.0.
#   cmake -S native -B build/qt -DOOREXX_PREFIX=/usr     (include/oorexxapi.h and lib/librexx.so)
#   cmake --build build/qt
cmake_minimum_required(VERSION 3.16)
project(ood3dqt C CXX)
set(CMAKE_CXX_STANDARD 17)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
set(CMAKE_C_STANDARD 99)
set(CMAKE_SKIP_RPATH ON)            # found by LD_LIBRARY_PATH, beside liboodqt.so
set(OOREXX_PREFIX "/usr" CACHE PATH "ooRexx install prefix")
set(SOKOL_DIR "${CMAKE_CURRENT_SOURCE_DIR}/../vendor/sokol" CACHE PATH "sokol headers")
find_package(Qt6 REQUIRED COMPONENTS Gui Widgets)
find_package(OpenGL REQUIRED)
find_path(OOREXX_INCLUDE oorexxapi.h HINTS ${OOREXX_PREFIX}/include ${OOREXX_PREFIX}/include/ooRexx REQUIRED)
find_library(OOREXX_LIB rexx HINTS ${OOREXX_PREFIX}/lib ${OOREXX_PREFIX}/lib64 REQUIRED)
find_library(OOREXXAPI_LIB rexxapi HINTS ${OOREXX_PREFIX}/lib ${OOREXX_PREFIX}/lib64 REQUIRED)
add_library(ood3dqt SHARED ood3d_qt.cpp ood3d.c)
set_source_files_properties(ood3d.c PROPERTIES COMPILE_DEFINITIONS "SOKOL_GLCORE;_POSIX_C_SOURCE=200809L")
target_compile_definitions(ood3dqt PRIVATE SOKOL_GLCORE)
target_include_directories(ood3dqt PRIVATE ${OOREXX_INCLUDE} ${SOKOL_DIR} ${CMAKE_CURRENT_SOURCE_DIR})
target_link_libraries(ood3dqt PRIVATE Qt6::Gui Qt6::Widgets OpenGL::GL ${OOREXX_LIB} ${OOREXXAPI_LIB})
