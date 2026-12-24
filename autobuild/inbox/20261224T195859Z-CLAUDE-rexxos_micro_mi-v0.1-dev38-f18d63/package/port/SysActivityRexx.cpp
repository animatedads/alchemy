// Compile only against the pinned, genuine ooRexx source, never a mock Activity.
#include "RexxCore.h"
#include "SysThread.hpp"
#include "ActivityManager.hpp"
#include "Activity.hpp"
#include "SysActivity.hpp"
#include <type_traits>
static_assert(std::is_same<thread_id_t,umi::ActivityId>::value,"native thread identity ABI mismatch");
static void *runActivity(void *arg) {
    static_cast<Activity *>(arg)->runThread();
    return nullptr;
}
void SysActivity::create(Activity *activity,size_t stackSize) {
    if(!activity || start(stackSize,runActivity,activity)!=0)
        reportException(Error_System_service_service,"ERROR CREATING THREAD");
}
