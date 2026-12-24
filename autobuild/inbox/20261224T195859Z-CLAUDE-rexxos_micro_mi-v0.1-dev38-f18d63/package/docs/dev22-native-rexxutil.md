# Native RexxUtil profile (dev22)
Architecture: Tom Dyer. Native guest: ChatGPT.

Remove ten optional UNIX-specific RexxUtil registrations, rather than implementing an OS or adding dummy routines. The upstream RexxUtilCommon.cpp includes SysRexxUtilFunctions.h twice, for prototypes and the package registration table. The native profile generates an include overlay from the exact verified r13938 header; the common routines, 11 semaphore registrations and platform message/version/error text routines are retained. It omits SysSetPriority, SysFork, SysWait (process wait, not semaphore wait), SysCreatePipe, SysCls, SysGetKey, SysMkDir, SysSetFileDateTime, SysGetFileDateTime and SysQueryProcess. Calendar time and logical metadata are separate native services. Applications requiring omitted routines are not supported by this profile.

## Reproduction
Run the inherited adapter builds (see previous README) and then:

```
python3 tests/native_rexxutil_profile.py /verified/r13938 /configured/compile_commands.json /new/profile
python3 tests/native_link_census.py /verified/203-objects /new/control --native-names --rexxutil-object /new/profile/control.o
python3 tests/native_link_census.py /verified/203-objects /new/candidate --native-names --rexxutil-object /new/profile/candidate.o
```

The profile verifies the full upstream source tree and checks that the configured translation unit and header match it. Both control and candidate are compiled with the same native-oriented codegen flags; only the registration header is different. Use the candidate object for future native linkage, not the full hosted registration table. Existing compiled adapter objects are required by the census. No other interpreter unit is rebuilt. The two relocatable link passes succeed for both versions. Strong undefined 99 -> 89; weak 8 -> 8; exactly the ten omitted names removed. No new undefined references. Logs and symbol lists in evidence/dev22. No changes to the underlying source tree.

This is not a final native link. The existing genuine rexx.img was generated with the full hosted registry; its compatibility with the reduced native registry needs actual restoration qualification, or a new matching image generated with this registration profile. Do not claim those images are interchangeable. Native boot images and adapters unchanged; prior regression evidence retained, full suite not rerun for this registration-only change. No actual interpreter execution, production ABI2 or Autobuilder publication yet.
