root=SysTempFileName("/tmp/placement-job-????????")
ignore=SysFileDelete(root)
.GpuKitFiles~makeTree(root||"/route")
.GpuKitFiles~makeTree(root||"/hf")
conf=root||"/hf/config"
.GpuKitFiles~writeLines(conf,.array~of("MODE FIXTURE","STATE_DIR" root||"/hf","FIXTURE_BEHAVIOUR normal"))
f=root||"/providers"
.GpuKitFiles~writeLines(f,.array~of("state_dir" root||"/route","placement_id test-placement","included huggingface" conf "fixture-account"))
provider=.GpuMatmulJob~providerFor("auto",f)
say "provider list" provider~providers~makeString("L",",")
mat=.GpuMatmulJob~new(2,3,2)
job=.Gpu~new(provider,.true)~submit(mat~task("EXACT","ANY",20),"job-api-001")
job~wait(60,1)
if job~state\=="SUCCEEDED" then exit 1
verify=mat~verify(job~result["C"])
if \verify["OK"] then exit 1
say "verified" verify["COUNT"] "values, mismatches" verify["MISMATCHES"]
say "PASS gpu_jobs v0.1-dev2 auto provider API through hardened placement fixture"
::requires "GpuMatmulJob.cls"
