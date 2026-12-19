/* Architecture Tom Dyer; integration ChatGPT.
 * Trusted host composition of the already qualified deadline stream.
 * A fresh absolute budget starts at each established socket, not each frame.
 * Clock ownership remains with the host; no fallback.
 */
::class QueueSocketDeadlineFactory public
::method init
  expose clock budgetMs
  use strict arg clock,budgetMs=5000
  if clock == .nil then raise syntax 88.900 array("Monotonic clock required")
  if \clock~hasMethod("MONOTONICNANOS") then raise syntax 88.900 array("Monotonic clock required")
  if \datatype(budgetMs,"W") | budgetMs < 1 then raise syntax 88.900 array("Invalid session budget")
::method wrap
  expose clock budgetMs
  use strict arg socketObject
  return .QueueSocketDeadlineStream~new(socketObject,clock,budgetMs)
::requires "QueueSocketDeadlineStream.cls"
