/* A REXX Routine loaded via newFile must preserve the injected object. */
use strict arg name,proxy,work
if work\=="work" then return .false
return proxy~verify(name)
