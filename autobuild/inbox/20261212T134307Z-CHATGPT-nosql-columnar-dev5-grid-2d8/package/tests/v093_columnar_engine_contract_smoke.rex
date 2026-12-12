/* NoSQLServerSQL invokes queryPatternLog on SELECT with WHERE even if
 * an optional engine has already pushed the query into columnar projection.
 * A queryLog attribute is not a drop-in substitute for that public method.
 */
engine=.NoSQLColumnarEngine~new(.NoSQLColumnarMemoryPort~new)
if \engine~hasMethod('queryPatternLog') then do
  say 'FAIL: SQL executor missing queryPatternLog compatibility method'
  exit 1
end
log=engine~queryPatternLog
if log == .nil then do
  say 'FAIL: queryPatternLog returned no log'
  exit 1
end
ignored=log~record('observations',.nil,12,6)
say 'PASS queryPatternLog selected-engine compatibility port'
exit 0
::requires "../src/NoSQLServerColumnar.cls"
