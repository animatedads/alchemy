#!/bin/sh
set -eu
cd "$(dirname "$0")"
"${CXX:-g++}" -std=c++17 -O3 -I ../performance_slam_v0.18_character_collision/code code/trajectory_kernel.cpp -o code/trajectory_kernel
