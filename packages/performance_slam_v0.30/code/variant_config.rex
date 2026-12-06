/* Isolate outputs; reuse the same source cohort, expression cues, and guards. */
parse arg path schedule
base="../performance_slam_v0.28"
v27="../performance_slam_v0.27"
c=.json~fromJsonFile(base"/work/trial_compose.json")
c["timingSchedule"]=schedule;c["output"]=path"/unqualified.json";c["plan"]=path"/plan.json"
.json~toJsonFile(path"/compose.json",c)
c=.json~fromJsonFile(v27"/config/ph_collision.json")
c["input"]=path"/unqualified.json";c["kernel"]=base"/work/collision_kernel";c["kernelInput"]=path"/collision.in";c["kernelOutput"]=path"/collision.out";c["report"]=path"/collision_report.json";c["output"]=path"/collision.json"
.json~toJsonFile(path"/collision_config.json",c)
c=.json~fromJsonFile(v27"/config/ph_trajectory.json")
c["input"]=path"/collision.json";c["kernel"]=base"/work/trajectory_kernel";c["kernelInput"]=path"/trajectory.in";c["kernelOutput"]=path"/trajectory.out";c["report"]=path"/trajectory_report.json";c["output"]=path"/track.json"
.json~toJsonFile(path"/trajectory_config.json",c)
exit 0
::requires "json.cls"
