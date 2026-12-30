// Candidate native replacement for upstream r13938 MemorySupport.cpp.
// This translation unit is compiled only against the real upstream headers.
#include "RexxCore.h"
#include "SysThread.hpp"
#include "RexxMemory.hpp"
#include "ActivityManager.hpp"
#include "SystemInterpreter.hpp"
#include "Memory.hpp"
#include "MemoryPort.hpp"
void *SystemInterpreter::allocateResultMemory(size_t size) { return umi::allocate_result(size); }
void SystemInterpreter::releaseResultMemory(void *p) { if(!umi::release_memory(p)) __builtin_trap(); }
void *SystemInterpreter::allocateSegmentMemory(size_t size) { return umi::allocate_segment(size); }
void SystemInterpreter::releaseSegmentMemory(void *p) { if(!umi::release_memory(p)) __builtin_trap(); }
