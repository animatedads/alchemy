/* NoSQLServer v0.87 - Instrumentation Mesh observation for query/bulk results */

::requires "csvStream.cls"
::requires "yaml.cls"
::requires "json.cls"
::requires "AlchemyObject.cls"

::class Error public
::constant SUCCESS          "SUCCESS"
::constant NOTEXECUTED      "NOTEXECUTED"
::constant FAILED           "FAILED"
::constant INVALIDSTATE     "INVALIDSTATE"
::constant INVALIDARGUMENT  "INVALIDARGUMENT"
::constant NOTFOUND         "NOTFOUND"
::constant ALREADYEXISTS    "ALREADYEXISTS"
::constant SCHEMAERROR      "SCHEMAERROR"
::constant STORAGEERROR     "STORAGEERROR"
::constant SQLERROR         "SQLERROR"
::constant SQLPARSEERROR    "SQLPARSEERROR"
::constant SQLUNSUPPORTED   "SQLUNSUPPORTED"
::constant CONSTRAINT       "CONSTRAINT"
::constant TYPEERROR        "TYPEERROR"
::constant UNKNOWN          "UNKNOWN"
::constant COMMITTED        "COMMITTED"
::constant ROLLEDBACK       "ROLLEDBACK"
::constant UNSUPPORTED      "SQLUNSUPPORTED"
::constant DATABASEERROR    "SQLERROR"
::constant TRANSACTIONFAILED "TRANSACTIONFAILED"
::constant STATEMENTFAILED  "SQLERROR"
::constant PREPAREFAILED    "PREPAREFAILED"
::constant PARAMETERCOUNT   "PARAMETERCOUNT"
::constant DUPLICATEPREPARED "DUPLICATEPREPARED"
::constant INVALIDSAVEPOINT "INVALIDSAVEPOINT"
::constant INVALIDOPERATION "INVALIDOPERATION"
::constant SYNTAXERROR      "SQLPARSEERROR"
::constant CONSTRAINTVIOLATION "CONSTRAINT"
::constant DUPLICATEKEY     "CONSTRAINT"
::constant DATABASENOTFOUND "NOTFOUND"
::constant CONNECTIONFAILED "CONNECTIONFAILED"
::constant PERMISSIONDENIED "PERMISSIONDENIED"
::constant TIMEOUT          "TIMEOUT"
::constant INVALIDPARAMETER "TYPEERROR"
::constant AUTHENTICATIONFAILED "AUTHENTICATIONFAILED"
::constant DATABASEUNAVAILABLE "DATABASEUNAVAILABLE"
::constant INVALIDCONNECTION "INVALIDCONNECTION"
::constant DEADLOCK "DEADLOCK"
::constant SERIALIZATIONFAILURE "SERIALIZATIONFAILURE"
::constant LOCKTIMEOUT "LOCKTIMEOUT"

::class NoSQLServerBuild public
::constant PRODUCT       "NoSQLServer"
::constant RELEASE       "0.94-dev23"
::constant SQLLEVEL      "0.94-dev23"
::constant ENGINE        "FILE"
::constant STORAGE       "YAML+DELIMITED"

/*
 * House-object integration.
 *
 * Data/value objects remain deliberately lightweight. Stateful engines,
 * runtime/facade objects and transaction/core adapters inherit AlchemyObject
 * so identity, lifecycle evidence, contracts, telemetry and sealed
 * introspection are available at the service boundary.
 *
 * Security/sealing remain host-configured: existing constructor calls require
 * no new arguments and preserve classic NoSQLServer behaviour.
 */
::class NoSQLAlchemyObject subclass AlchemyObject public
::constant ALCHEMY_OBJECTS_VERSION "0.8"

::method init public
  expose nosqlAlchemySealer nosqlAlchemyAuthority
  use strict arg role = "NOSQL_OBJECT", sealer = .nil, authority = .nil
  nosqlAlchemySealer = sealer
  nosqlAlchemyAuthority = authority
  role = role~string~translate
  metadata = .directory~new
  metadata["PURPOSE"] = "NoSQLServer " || role
  metadata["PRODUCT"] = .NoSQLServerBuild~PRODUCT
  metadata["PACKAGE"] = .NoSQLServerBuild~PRODUCT
  metadata["PACKAGE_VERSION"] = .NoSQLServerBuild~RELEASE
  metadata["ROLE"] = role
  metadata["AUTHORSHIP"] = .array~of("NoSQLServer project")
  metadata["STANDARDS"] = .array~of("ALCHEMY-HOUSE-OBJECT-0.8", "NOSQLSERVER-SERVICE-BOUNDARY-0.84")
  metadata["DESIGN_LIMITATIONS"] = .array~of("Value and hot-path objects intentionally remain lightweight", "Alchemy security/evidence facilities are host-configured and SECURE_READY is never implied", "Alchemy construction/inspection evidence is observability and does not confer SQL or storage authority")
  /* Preferred Alchemy v0.8 construction: enter the universal base through
     INIT:SUPER so construction provenance records INIT rather than the legacy
     initAlchemy compatibility entrypoint. */
  forward class (super) array (metadata, sealer, authority) continue
  self~registerExternalRequirement("library", "alchemy_objects", self~ALCHEMY_OBJECTS_VERSION, .true)
  self~registerInstrumentationPoint("NOSQL." || role || ".USE", "NoSQLServer service-boundary usage", .true, "COLLAPSE", "INTERNAL")
  return self

/* Compatibility path for downstream subclasses written against v0.77/v0.78.
   New NoSQLServer-owned descendants call self~init:super(...). */
::method initNoSQLAlchemy protected
  use arg role, sealer = .nil, authority = .nil
  return self~sendWith(.array~of("INIT", .NoSQLAlchemyObject), .array~of(role, sealer, authority))

::method noSQLAlchemySealer protected
  expose nosqlAlchemySealer
  return nosqlAlchemySealer

::method noSQLAlchemyAuthority protected
  expose nosqlAlchemyAuthority
  return nosqlAlchemyAuthority

::method registerNoSQLMethod protected
  use arg name, purpose, sideEffects = "UNKNOWN", securitySensitivity = "NORMAL", authorityEffect = "NONE"
  self~registerMethodContract(name, purpose, .array~new, "ANY", .false, "AUTO", "CUSTOMER", securitySensitivity, sideEffects, authorityEffect)
  return self


/*
 * Optional Unicode text support.
 *
 * NoSQLServer remains classic-string first.  TUTOR is deliberately not a
 * ::REQUIRES dependency: applications opt in by calling
 *   .NoSQLUnicodeSupport~enable(tutorRoot)
 * and by declaring textMode: UNICODE on the relevant VARCHAR/TEXT columns.
 *
 * TUTOR Text values validate UTF-8, normalize to NFC and expose grapheme-aware
 * length/substr/case operations.  Ordering remains deterministic Unicode
 * code-point/UTF-8 order; locale collation is not claimed.
 */
::class NoSQLUnicodeSupport public

::method available class
  if \.local~hasIndex("TEXT") then return .false
  if \.local~hasIndex("CODEPOINTS") then return .false
  return .true

::method enable class
  use arg tutorRoot
  if self~available then return .true
  if tutorRoot == .nil then raise syntax 93.900 additional("Unicode support requires a TUTOR root")
  root = tutorRoot~string~strip
  if root = "" then raise syntax 93.900 additional("Unicode support requires a TUTOR root")

  unicodeFile = root || "/bin/Unicode.cls"
  if stream(unicodeFile, "c", "query exists") = "" then do
    unicodeFile = root || "/Unicode.cls"
    if stream(unicodeFile, "c", "query exists") = "" then ,
      raise syntax 93.900 additional("TUTOR Unicode.cls not found under:" root)
  end

  call (unicodeFile)
  if \self~available then raise syntax 93.900 additional("TUTOR loaded without Text/Codepoints classes")
  return .true

::method require class
  if \self~available then raise syntax 93.900 additional("UNICODE text mode requires optional TUTOR support; call NoSQLUnicodeSupport~enable(tutorRoot)")
  return .true

::method isUnicodeValue class
  use arg value
  if value == .nil then return .false
  if \self~available then return .false
  if value~isA(.Text) then return .true
  if value~isA(.Graphemes) then return .true
  if value~isA(.Codepoints) then return .true
  return .false

::method text class
  use arg value
  self~require
  if value == .nil then return .nil
  if value~isA(.Text) then return value
  return .Text~new(value~string)

::method raw class
  use arg value
  if value == .nil then return .nil
  if self~isUnicodeValue(value) then return value~makeString
  return value~string

::method compare class
  use arg left, operator, right
  if left == .nil then return .false
  if right == .nil then return .false
  l = self~text(left)~makeString
  r = self~text(right)~makeString
  op = operator~string
  select
    when op = "=" then return l == r
    when op = "<>" then return l \== r
    when op = "!=" then return l \== r
    when op = "<" then return l << r
    when op = "<=" then return l <<= r
    when op = ">" then return l >> r
    when op = ">=" then return l >>= r
    otherwise raise syntax 93.900 additional("Unsupported comparison operator:" op)
  end

::method compareValues class
  use arg left, right
  l = self~text(left)~makeString
  r = self~text(right)~makeString
  if l < r then return -1
  if l > r then return 1
  return 0

::method characterLength class
  use arg value
  if value == .nil then return .nil
  if self~isUnicodeValue(value) then return value~length
  return value~string~length

::method octetLength class
  use arg value
  if value == .nil then return .nil
  return self~raw(value)~length

::class NoSQLServerVersionInfo public
::attribute product
::attribute release
::attribute engine
::attribute storage
::attribute storageFormatVersion
::attribute sqlLevel
::attribute runtimeVersion
::attribute runtimeLanguageLevel
::attribute platform
::attribute architecture
::attribute features

::method init
  use arg storageFormatVersion = 1
  self~product = .NoSQLServerBuild~PRODUCT
  self~release = .NoSQLServerBuild~RELEASE
  self~engine = .NoSQLServerBuild~ENGINE
  self~storage = .NoSQLServerBuild~STORAGE
  self~storageFormatVersion = storageFormatVersion
  self~sqlLevel = .NoSQLServerBuild~SQLLEVEL
  self~runtimeVersion = .rexxinfo~version
  self~runtimeLanguageLevel = .rexxinfo~languageLevel
  self~platform = .rexxinfo~platform
  self~architecture = .rexxinfo~architecture
  f = .array~new
  f~append("DDL")
  f~append("CRUD")
  f~append("PER_TABLE_DELIMITERS")
  f~append("ADAPTIVE_INDEXES")
  f~append("JOIN_MAPS")
  f~append("LEFT_JOIN")
  f~append("RIGHT_JOIN")
  f~append("FULL_OUTER_JOIN")
  f~append("UNION")
  f~append("INTERSECT")
  f~append("EXCEPT")
  f~append("CORRELATED_UPDATE")
  f~append("SUBQUERY_DELETE")
  f~append("CROSS_JOIN_SCALAR_FILTER")
  f~append("CAST_VARCHAR")
  f~append("WINDOW_RUNNING_AGGREGATE")
  f~append("WINDOW_RUNNING_SUM")
  f~append("WINDOW_RUNNING_COUNT")
  f~append("WINDOW_RUNNING_AVG")
  f~append("WINDOW_RUNNING_MIN_MAX")
  f~append("WINDOW_PARTITION_AGGREGATE")
  f~append("DERIVED_WINDOW_FILTER")
  f~append("WINDOW_LAG_LEAD")
  f~append("WINDOW_NTILE")
  f~append("AGGREGATE_FILTER")
  f~append("NAMED_WINDOWS")
  f~append("ORDER_BY_NULLS")
  f~append("INSERT_POSITIONAL_VALUES")
  f~append("INSERT_FLEXIBLE_WHITESPACE")
  f~append("SQL_FLEXIBLE_WHITESPACE")
  f~append("LIMIT_OFFSET")
  f~append("FETCH_WITH_TIES")
  f~append("DATABASE_EVENTS")
  f~append("MUTATION_EVENT_VETO")
  f~append("FOREIGN_KEYS")
  f~append("FOREIGN_KEY_RESTRICT")
  f~append("STAGED_MUTATION_GRAPH")
  f~append("FOREIGN_KEY_CASCADE")
  f~append("FOREIGN_KEY_SET_NULL")
  f~append("COMMIT_EVENTS")
  f~append("ORDER_BY_MERGESORT")
  f~append("ORDER_BY_TOP_N")
  f~append("VALUES_TABLE_SOURCE")
  f~append("APPEND_ONLY_SINGLE_INSERT")
  f~append("PHYSICAL_TOMBSTONES")
  f~append("APPEND_TOMBSTONE_UPDATE")
  f~append("TOMBSTONE_DELETE")
  f~append("TABLE_COMPACTION")
  f~append("RUNTIME_PK_CACHE")
  f~append("PK_PHYSICAL_LOCATOR")
  f~append("SQL_SINGLE_INSERT_APPEND")
  f~append("TABLE_READ_PORT")
  f~append("OBJECT_TABLE_SELECT")
  f~append("OBJECT_TABLE_JOIN")
  f~append("OBJECT_TABLE_AGGREGATE")
  f~append("OBJECT_TABLE_UPDATE")
  f~append("OBJECT_TABLE_INSERT")
  f~append("OBJECT_TABLE_DELETE")
  f~append("OBJECT_TABLE_SNAPSHOT")
  f~append("OBJECT_TABLE_EVENTS")
  f~append("FEDERATED_CATALOG")
  f~append("FILE_OBJECT_JOIN")
  f~append("WINDOW_ROW_NUMBER")
  f~append("WINDOW_RANK")
  f~append("WINDOW_DENSE_RANK")
  f~append("WINDOW_PARTITION_BY")
  f~append("WINDOW_ORDER_BY")
  f~append("RECURSIVE_CTE")
  f~append("PREDICATE_CONCAT_EXPRESSION")
  f~append("JOIN_ON_SCALAR_SUBQUERY")
  f~append("UPDATE_FROM")
  f~append("DELETE_USING")
  f~append("JOURNAL_UTC_TIMESTAMP")
  f~append("UNION_CORRESPONDING")
  f~append("SET_CORRESPONDING_BY")
  f~append("MULTI_CTE")
  f~append("NATURAL_JOIN")
  f~append("GROUPING_SETS")
  f~append("ROLLUP")
  f~append("CUBE")
  f~append("GEOPACKAGE_FEDERATION")
  f~append("SQLITE_NATIVE_BINARY_READ")
  f~append("SQLITE_NATIVE_RELATION_PROVIDER")
  f~append("GEOMETRY_TYPED_VALUE")
  f~append("SPATIAL_POINT_POLYGON_FUNCTIONS")
  f~append("ALCHEMY_OBJECT_BASE_0_8")
  f~append("ALCHEMY_OBJECT_STANDARD_0_8")
  f~append("ALCHEMY_OBJECT_INIT_SUPER_CONSTRUCTION")
  f~append("ALCHEMY_OBJECT_ADOPTION_CHECKPOINT")
  f~append("ALCHEMY_OBJECT_EXECUTION_PROVENANCE")
  f~append("ST_WITHIN_POINT_POLYGON")
  f~append("ST_INTERSECTS_POINT_POLYGON")
  f~append("ST_GEOMETRY_ACCESSORS")
  f~append("REGISTERED_SCALAR_FUNCTIONS")
  f~append("DATABASE_CORE_V034_GEOMETRY")
  f~append("DATABASE_CORE_V034_RELATIONAL_SOURCE")
  f~append("FEDERATED_DATABASE_FACADE")
  f~append("FEDERATED_PROVIDER_NEUTRAL_METADATA")
  f~append("FEDERATED_PROVIDER_NEUTRAL_MUTATION_DISPATCH")
  f~append("RECURSIVE_CTE_UNION_ALL")
  f~append("RECURSIVE_IN_SUBQUERY")
  f~append("AGGREGATES")
  f~append("GROUP_BY")
  f~append("PREDICATE_FUNCTIONS")
  f~append("MULTI_INNER_JOIN")
  f~append("INNER_JOIN_GENERAL_ON_PREDICATE")
  f~append("JSON_EXPLICIT_RELATION_PROJECTION")
  f~append("JSON_NESTED_PATH_PROJECTION")
  f~append("OPTIONAL_TUTOR_UNICODE")
  f~append("UNICODE_NFC_TEXT")
  f~append("UNICODE_GRAPHEME_FUNCTIONS")
  f~append("PROJECTION_ARITHMETIC")
  f~append("CASE_EXPRESSIONS")
  f~append("STRING_CONCAT")
  f~append("ORDER_BY_EXPRESSIONS")
  f~append("CORRELATED_SCALAR_SUBQUERY")
  f~append("SELECT_LIST_SUBQUERY")
  f~append("AGGREGATE_EXPRESSIONS")
  f~append("SELECT_SCALAR_FUNCTIONS")
  f~append("SELECT_CASE_EXPRESSIONS")
  f~append("HAVING")
  f~append("DERIVED_TABLES")
  f~append("AGGREGATE_JOIN_SOURCES")
  f~append("DERIVED_AGGREGATES")
  f~append("COALESCE")
  f~append("CORRELATED_AGGREGATE_SUBQUERY")
  f~append("EXISTS_SUBQUERY")
  f~append("NOT_EXISTS_SUBQUERY")
  f~append("CORRELATED_HAVING")
  f~append("NESTED_CORRELATION")
  f~append("POSITIONAL_UNION")
  f~append("DERIVED_UNION")
  f~append("ROW_VALUE_IN")
  f~append("QUANTIFIED_COMPARISON")
  f~append("GROUP_BY_EXPRESSIONS")
  f~append("DISTINCT")
  f~append("BULK_RESULT_MATERIALISATION")
  f~append("BULK_JSON_RESULT")
  f~append("COUNT_DISTINCT")
  f~append("ORDER_BY_PROJECTION_ALIAS")
  f~append("NESTED_CASE_SUBQUERY")
  f~append("ANY_SOME")
  f~append("ALL")
  f~append("LIKE")
  f~append("BETWEEN")
  f~append("TRANSACTIONS")
  f~append("TRANSACTION_RECOVERY")
  f~append("SAVEPOINTS")
  f~append("PREPARED_STATEMENTS")
  f~append("PREPARED_BATCH")
  f~append("TYPED_RESULTS")
  f~append("NOT_IN_SUBQUERY")
  f~append("NULLIF")
  f~append("AGGREGATE_ARITHMETIC")
  f~append("CORRELATED_DELETE_AGGREGATE")
  f~append("NESTED_CORRELATED_CASE")
  f~append("RESULT_METADATA")
  f~append("DATABASE_CORE_ADAPTER")
  f~append("RESULT_SCHEMA")
  f~append("MUTATION_RESULTS")
  f~append("PREPARED_MUTATION_RESULTS")
  f~append("TRANSACTION_RETRY")
  f~append("TRANSACTION_ISOLATION")
  f~append("TRANSACTION_READ_ONLY")
  self~features = f

::method supports
  use arg feature
  if feature == .nil then return .false
  wanted = feature~string
  do item over self~features
    if item~string~caselessEquals(wanted) then return .true
  end
  return .false

::method string
  return self~product || " " || self~release || -
    " [engine=" || self~engine || -
    "; storage=" || self~storage || -
    "; format=" || self~storageFormatVersion || -
    "; SQL=" || self~sqlLevel || -
    "; ooRexx=" || self~runtimeVersion || -
    " lang=" || self~runtimeLanguageLevel || -
    "; " || self~platform || "/" || self~architecture || "]"

::class DatabaseOperationType public
::constant OPERATION          "OPERATION"
::constant STATEMENT          "STATEMENT"
::constant EXECUTE            "EXECUTE"
::constant QUERY              "SELECT"
::constant PREPAREDSTATEMENT  "PREPAREDSTATEMENT"
::constant PREPAREDEXECUTION  "PREPAREDEXECUTION"
::constant PREPAREDBATCH      "PREPAREDBATCH"
::constant SAVEPOINT          "SAVEPOINT"
::constant ROLLBACKTOSAVEPOINT "ROLLBACKTOSAVEPOINT"
::constant BEGIN              "BEGIN"
::constant COMMIT             "COMMIT"
::constant ROLLBACK           "ROLLBACK"
::constant CREATE             "CREATE_TABLE"
::constant DROP               "DROP_TABLE"
::constant INSERT             "INSERT"
::constant UPDATE             "UPDATE"
::constant DELETE             "DELETE"
::constant INSPECT            "INSPECT"
::constant MAINTENANCE        "MAINTENANCE"
::constant CREATE_TABLE       "CREATE_TABLE"
::constant DROP_TABLE         "DROP_TABLE"
::constant SELECT             "SELECT"
::constant BUILD_INDEX        "BUILD_INDEX"
::constant BUILD_JOIN_MAP     "BUILD_JOIN_MAP"
::constant BACKUP             "BACKUP"
::constant RESTORE            "RESTORE"
::constant EXPORT             "EXPORT"
::constant IMPORT             "IMPORT"
::constant REPLICATION        "REPLICATION"

::class DatabaseResult public
::attribute status
::attribute error
::attribute message
::attribute operationType
::attribute rows
::attribute affectedRows
::attribute accessPath
::attribute rowsScanned
::attribute snapshotGeneration
::attribute indexedThrough
::attribute leftIndexedThrough
::attribute rightIndexedThrough
::attribute metadata
::attribute columnNames                    /* dev22: the names in a row~values, in the order of the list of SELECT, or .nil when that is not known */
::attribute mutationGraph
::attribute instrumentation
::attribute bulkDirectories private
::attribute bulkJsonDirectories private
::attribute bulkJson private

::method init
  use arg operationType = .nil
  self~operationType = operationType
  self~status = .Error~SUCCESS
  self~error = .Error~SUCCESS
  self~message = ""
  self~rows = .array~new
  self~affectedRows = 0
  self~accessPath = "UNPLANNED"
  self~rowsScanned = 0
  self~snapshotGeneration = 0
  self~indexedThrough = 0
  self~leftIndexedThrough = 0
  self~rightIndexedThrough = 0
  self~metadata = .nil
  self~columnNames = .nil
  self~instrumentation = .nil
  self~bulkDirectories = .nil
  self~bulkJsonDirectories = .nil
  self~bulkJson = .nil

::method rowCount
  return self~rows~items

/*
 * v0.86 bulk result boundary.
 * asArray is intentionally zero-copy: callers already holding a materialised
 * result must not pay for another 1,400-row traversal merely to obtain an
 * Array.  asDirectories/asJson perform one explicit typed projection pass.
 */
::method asArray
  return self~rows

::method asDirectories
  expose bulkDirectories instrumentation
  if bulkDirectories \== .nil then do
    self~emitBulkEvent("MATERIALISE_CACHE_HIT", "DIRECTORY", 0, 0)
    return bulkDirectories
  end
  started = time("E")
  bulkDirectories = .DatabaseBulkMaterializer~directories(self~rows, self~metadata)
  elapsed = time("E") - started
  self~emitBulkEvent("MATERIALISE_COMPLETED", "DIRECTORY", elapsed, 0)
  return bulkDirectories

::method asJson
  expose bulkJson bulkJsonDirectories instrumentation
  if bulkJson \== .nil then do
    self~emitBulkEvent("JSON_CACHE_HIT", "JSON", 0, bulkJson~length)
    return bulkJson
  end
  if bulkJsonDirectories == .nil then do
    started = time("E")
    bulkJsonDirectories = .DatabaseBulkMaterializer~jsonDirectories(self~rows, self~metadata)
    elapsed = time("E") - started
    self~emitBulkEvent("MATERIALISE_COMPLETED", "JSON", elapsed, 0)
  end
  started = time("E")
  bulkJson = .json~toJSON(bulkJsonDirectories)
  elapsed = time("E") - started
  self~emitBulkEvent("JSON_COMPLETED", "JSON", elapsed, bulkJson~length)
  return bulkJson

::method emitBulkEvent private
  use arg eventName, projection, seconds = 0, bytes = 0
  if self~instrumentation == .nil then return
  if \self~instrumentation~hasMethod("databaseEvent") then return
  data = .directory~new
  rows = self~rows~items
  fields = 0
  if rows > 0 then do
    firstRow = self~rows[1]
    if firstRow~hasMethod("values") then fields = firstRow~values~items
  end
  data["rows"] = rows
  data["fields"] = fields
  data["values"] = rows * fields
  data["seconds"] = seconds
  data["bytes"] = bytes
  data["projection"] = projection
  self~instrumentation~databaseEvent(.NoSQLServerBuild~PRODUCT, eventName, data)
  return

::method fail
  use arg errorCode, message = ""
  self~status = .Error~NOTEXECUTED
  self~error = errorCode
  self~message = message
  return self

::class DelimiterDefinition public
::attribute kind
::attribute source
::attribute resolved
::attribute display

::method init
  use arg spec
  if spec == .nil then spec = ","

  if spec~isA(.table) then do
    hexValue = spec["hex"]
    if hexValue == .nil then hexValue = spec["HEX"]
    if hexValue \== .nil then do
      hexValue = hexValue~string~strip~translate
      valid = .true
      if hexValue~length // 2 \= 0 then valid = .false
      if valid then do
        if hexValue~verify("0123456789ABCDEF") \= 0 then valid = .false
      end
      if \valid then raise syntax 93.900 additional("Invalid hexadecimal delimiter:" hexValue)
      self~kind = "HEX"
      self~source = hexValue
      self~resolved = x2c(hexValue)
      self~display = "HEX:" || hexValue
      return
    end
  end

  value = spec~string
  if value~translate~startsWith("HEX:") then do
    hexValue = value~substr(5)~strip~translate
    valid = .true
    if hexValue~length // 2 \= 0 then valid = .false
    if valid then do
      if hexValue~verify("0123456789ABCDEF") \= 0 then valid = .false
    end
    if \valid then raise syntax 93.900 additional("Invalid hexadecimal delimiter:" hexValue)
    self~kind = "HEX"
    self~source = hexValue
    self~resolved = x2c(hexValue)
    self~display = "HEX:" || hexValue
    return
  end

  select
    when value~caselessEquals("TAB") then do
      self~kind = "TAB"
      self~source = "TAB"
      self~resolved = "09"x
      self~display = "TAB"
    end
    when value~caselessEquals("COMMA") then do
      self~kind = "CHAR"
      self~source = ","
      self~resolved = ","
      self~display = ","
    end
    otherwise do
      self~kind = "CHAR"
      self~source = value
      self~resolved = value
      self~display = value
    end
  end

  if self~resolved~length = 0 then raise syntax 93.900 additional("Delimiter may not be empty")

::method yamlValue
  if self~kind = "HEX" then do
    t = .table~new
    t["hex"] = self~source
    return t
  end
  return self~source

/* One number, one text, however it was written (dev12): 1.0, 01 and 1E0 give 1. Keys are compared by it.
   It works on the digits, not by arithmetic, so it is exact at any length. A plain number is its own key. */
::class NoSQLNumberKey public
::method of class
  use strict arg value
  text = value~string
  if text~length > 0 & text~length <= 40 then if text~verify("0123456789") = 0 & text~left(1) \== "0" then return text
  if \datatype(text, "N") then return text
  text = text~space(0)~upper
  sign = ""
  if text~left(1) == "-" then sign = "-"
  text = text~strip("L", "+")~strip("L", "-")
  parse var text mantissa "E" exponent
  if exponent == "" then exponent = 0
  parse var mantissa whole "." fraction
  exponent = exponent - fraction~length
  digits = (whole || fraction)~strip("L", "0")
  if digits == "" then return "0"
  shorter = digits~strip("T", "0")
  exponent = exponent + digits~length - shorter~length
  if exponent >= 0 & exponent <= 40 then return sign || shorter || copies("0", exponent)
  point = shorter~length + exponent
  if exponent < 0 & point > 0 then return sign || shorter~left(point) || "." || shorter~substr(point + 1)
  if exponent < 0 & point >= -40 then return sign || "0." || copies("0", -point) || shorter
  return sign || shorter || "E" || exponent

::class NoSQLIntegerSupport public

/*
 * INTEGER lexical validation must not depend on the caller's NUMERIC DIGITS.
 * Rexx DATATYPE(value, "W") is precision-sensitive for sufficiently long
 * numbers, so validate the integer spelling directly instead.
 */
::method isInteger class
  use arg value
  if value == .nil then return .false
  text = value~string~strip
  if text~length = 0 then return .false
  start = 1
  first = text~substr(1, 1)
  if first = "+" | first = "-" then do
    if text~length = 1 then return .false
    start = 2
  end
  do i = start to text~length
    ch = text~substr(i, 1)
    if "0123456789"~pos(ch) = 0 then return .false
  end
  return .true

/* Exact signed-integer comparison without numeric coercion. */
::method compare class
  use arg left, right
  if \self~isInteger(left) | \self~isInteger(right) then ,
    raise syntax 93.900 additional("Exact integer comparison requires INTEGER operands")

  lp = self~parts(left)
  rp = self~parts(right)
  lsign = lp[1]; lmag = lp[2]
  rsign = rp[1]; rmag = rp[2]

  if lsign < rsign then return -1
  if lsign > rsign then return 1
  if lmag = "0" & rmag = "0" then return 0

  magcmp = self~compareMagnitude(lmag, rmag)
  if lsign < 0 then return -magcmp
  return magcmp

::method parts class private
  use arg value
  text = value~string~strip
  sign = 1
  first = text~substr(1, 1)
  if first = "-" then do
    sign = -1
    text = text~substr(2)
  end
  else if first = "+" then text = text~substr(2)

  do while text~length > 1 & text~substr(1, 1) = "0"
    text = text~substr(2)
  end
  if text = "0" then sign = 1

  out = .array~new(2)
  out[1] = sign
  out[2] = text
  return out

::method compareMagnitude class private
  use arg left, right
  if left~length < right~length then return -1
  if left~length > right~length then return 1
  do i = 1 to left~length
    ld = "0123456789"~pos(left~substr(i, 1))
    rd = "0123456789"~pos(right~substr(i, 1))
    if ld < rd then return -1
    if ld > rd then return 1
  end
  return 0

::class DatabaseColumn public
::attribute name
::attribute type
::attribute nullable
::attribute unique
::attribute primaryKey
::attribute textMode
::attribute length                         /* dev15: VARCHAR(n) and CHAR(n): the n, or .nil when none was given */
::attribute fixed                          /* dev15: CHAR(n): always n characters, filled with blanks */
::attribute caseless                       /* dev19: a and A are the same in a comparison of this column (made where the SQL layer has caselessTexts) */
::attribute padded                         /* dev17: a VARCHAR made through the Db2 personality: compares without the blanks at its end */
::attribute precision                      /* dev17: DECIMAL(p,s): the p, or .nil when none was given */
::attribute scale                          /* dev17: DECIMAL(p,s): the s */
::attribute default                        /* dev23: what INSERT takes for it when it does not name it, as written, or .nil */
::attribute checks                         /* dev23: .Array of conditions, as written, or .nil */

::method init
  use arg name, type = "VARCHAR", nullable = .true, unique = .false, primaryKey = .false, textMode = "CLASSIC"
  self~length = .nil
  self~fixed = .false
  self~padded = .false
  self~caseless = .false
  self~precision = .nil
  self~scale = .nil
  self~default = .nil; self~checks = .nil
  self~name = name~string
  self~type = type~string~translate
  self~nullable = nullable
  self~unique = unique
  self~primaryKey = primaryKey
  self~textMode = textMode~string~translate
  if self~textMode \= "CLASSIC" & self~textMode \= "UNICODE" then ,
    raise syntax 93.900 additional("Unsupported textMode for" self~name || ":" self~textMode)
  if self~textMode = "UNICODE" then do
    if self~type \= "VARCHAR" & self~type \= "TEXT" then ,
      raise syntax 93.900 additional("textMode UNICODE is only valid for VARCHAR/TEXT columns:" self~name)
  end
  if self~primaryKey then self~nullable = .false

/* A text for a column with a length, as Db2 keeps it (dev15).  Longer than the column: blanks at the end are cut,
   and other characters are an error (SQLSTATE 22001).  Shorter, in CHAR(n): filled with blanks. */
::method keyOf                               /* dev23: two values that compare as equal have the same key: 1 and 1.00, 'ab' and 'ab ' in a CHAR or a Db2 VARCHAR, 'a' and 'A' in a caseless column */
  use strict arg value
  if self~type = "INTEGER" | self~type = "DECIMAL" then return .NoSQLNumberKey~of(value)
  if .NoSQLUnicodeSupport~isUnicodeValue(value) then return value~string
  value = value~string; if self~fixed | self~padded then value = value~strip("T"); if self~caseless then value = value~upper; return value
::method fitted
  use arg value
  if value == .nil then return value
  if self~type = "DECIMAL" & self~precision \== .nil then return self~fittedDecimal(value)
  if self~length == .nil then return value
  if self~type \= "VARCHAR" & self~type \= "TEXT" then return value
  unicode = .NoSQLUnicodeSupport~isUnicodeValue(value)
  if unicode then text = .NoSQLUnicodeSupport~raw(value)
  else text = value~string
  if unicode then have = .NoSQLUnicodeSupport~characterLength(value)
  else have = text~length
  if have > self~length then do
    if unicode then do
      whole = .NoSQLUnicodeSupport~text(text)
      rest = .NoSQLUnicodeSupport~raw(whole~substr(self~length + 1))
      if rest~strip \== "" then raise syntax 93.900 additional("Value too long for column" self~name || ":" .NoSQLUnicodeSupport~characterLength(.NoSQLUnicodeSupport~text(text~strip("T"))) "characters, and the column has" self~length)
      return whole~substr(1, self~length)
    end
    if text~substr(self~length + 1)~strip \== "" then raise syntax 93.900 additional("Value too long for column" self~name || ":" text~strip("T")~length "characters, and the column has" self~length)
    return text~left(self~length)
  end
  if self~fixed & have < self~length then do
    text = text || copies(" ", self~length - have)
    if unicode then return .NoSQLUnicodeSupport~text(text)
    return text
  end
  return value

/* A number for DECIMAL(p,s), as Db2 keeps it (dev17): digits behind the point beyond s are cut off, without an error;
   more than p - s digits before the point are an error (SQLSTATE 22003); it is kept with s digits behind the point. */
::method fittedDecimal private
  use arg value
  text = value~string~strip
  if \datatype(text, "N") then return value        /* coerce says what is wrong with it */
  numeric digits 100
  s = self~scale
  if s == .nil then s = 0
  kept = trunc(text, s)
  whole = trunc(kept)~strip("L", "-")~strip("L", "0")
  if whole~length > self~precision - s then raise syntax 93.900 additional("Value out of range for column" self~name || ":" text || ", and the column is DECIMAL(" || self~precision || "," || s || ")")
  if kept = 0 then kept = trunc(0, s)              /* no -0.00 */
  return kept

::method coerce
  use arg value
  if value == .nil then return .nil
  text = value~string
  select
    when self~type = "VARCHAR" then do
      if self~textMode = "UNICODE" then return .NoSQLUnicodeSupport~text(text)
      return text
    end
    when self~type = "TEXT" then do
      if self~textMode = "UNICODE" then return .NoSQLUnicodeSupport~text(text)
      return text
    end
    when self~type = "INTEGER" then do
      if \.NoSQLIntegerSupport~isInteger(text) then raise syntax 93.900 additional("Invalid INTEGER for" self~name || ":" text)
      return text
    end
    when self~type = "DECIMAL" then do
      if \datatype(text, "N") then raise syntax 93.900 additional("Invalid DECIMAL for" self~name || ":" text)
      return text
    end
    when self~type = "BOOLEAN" then do
      u = text~strip~translate
      if u = "TRUE" then return "TRUE"
      if u = "FALSE" then return "FALSE"
      if u = "1" then return "TRUE"
      if u = "0" then return "FALSE"
      raise syntax 93.900 additional("Invalid BOOLEAN for" self~name || ":" text)
    end
    when self~type = "DATE" then return text
    when self~type = "DATETIME" then return text
    when self~type = "BLOB" then return text
    when self~type = "GEOMETRY" then return value
    when self~type = "UNKNOWN" then return text
    otherwise raise syntax 93.900 additional("Unsupported column type:" self~type)
  end

::method compare
  use arg left, operator, right
  if left == .nil then return .false
  if right == .nil then return .false
  if self~type = "INTEGER" then if \.NoSQLIntegerSupport~isInteger(right~string) | \.NoSQLIntegerSupport~isInteger(left~string) then ,
    if datatype(left~string, "N") & datatype(right~string, "N") then return self~numericCompare(left~string, operator~string, right~string)      /* dev23: N > 1.5 and N = 2.0 said "Invalid INTEGER" */
  leftValue = self~coerce(left)
  rightValue = self~coerce(right)
  op = operator~string

  if self~type = "INTEGER" then do
    integerCmp = .NoSQLIntegerSupport~compare(leftValue, rightValue)
    select
      when op = "=" then return integerCmp = 0
      when op = "<>" then return integerCmp \= 0
      when op = "!=" then return integerCmp \= 0
      when op = "<" then return integerCmp < 0
      when op = "<=" then return integerCmp <= 0
      when op = ">" then return integerCmp > 0
      when op = ">=" then return integerCmp >= 0
      otherwise raise syntax 93.900 additional("Unsupported comparison operator:" op)
    end
  end
  if self~type = "DECIMAL" then do
    return self~numericCompare(leftValue, op, rightValue)
  end
  if self~type == "UNKNOWN" then if datatype(leftValue~string, "N") then if datatype(rightValue~string, "N") then return self~numericCompare(leftValue~string, op, rightValue~string)      /* dev23: a computed column of an inner query: 1 and 1.00 are one value */
  if self~textMode = "UNICODE" then return .NoSQLUnicodeSupport~compare(leftValue, op, rightValue)
  if self~fixed | self~padded then do        /* dev15: CHAR(n) compares without the blanks at the end, as Db2 does; dev17: so does a VARCHAR of the Db2 personality */
    leftValue = leftValue~strip("T")
    rightValue = rightValue~strip("T")
  end
  if self~caseless == .true then do          /* dev19 */
    leftValue = sqlUpperText(leftValue)
    rightValue = sqlUpperText(rightValue)
  end

  select      /* dev23: << and not <: the latter takes off blanks, and takes two texts of digits for numbers */
    when op = "=" then return leftValue == rightValue
    when op = "<>" then return leftValue \== rightValue
    when op = "!=" then return leftValue \== rightValue
    when op = "<" then return leftValue << rightValue
    when op = "<=" then return leftValue <<= rightValue
    when op = ">" then return leftValue >> rightValue
    when op = ">=" then return leftValue >>= rightValue
    otherwise raise syntax 93.900 additional("Unsupported comparison operator:" op)
  end

::method numericCompare private
  use arg leftValue, op, rightValue
  select
    when op = "=" then return leftValue = rightValue
    when op = "<>" then return leftValue \= rightValue
    when op = "!=" then return leftValue \= rightValue
    when op = "<" then return leftValue < rightValue
    when op = "<=" then return leftValue <= rightValue
    when op = ">" then return leftValue > rightValue
    when op = ">=" then return leftValue >= rightValue
    otherwise raise syntax 93.900 additional("Unsupported comparison operator:" op)
  end

::class TableDefinition public
::attribute name
::attribute columns
::attribute columnNames
::attribute delimiterDefinition
::attribute header
::attribute qualifier
::attribute nullToken
::attribute escapes                        /* dev18: are a carriage return, an escape character and the text of the null token kept by an escape? */
::attribute tombstoneHex
::attribute tombstoneByte
::attribute tombstoneThresholdBytes
::attribute yamlPath
::attribute primaryKey
::attribute uniqueConstraints
::attribute foreignKeys
::attribute generation
::attribute rowCount
::attribute defaultTextMode

::method init
  use arg source
  if source~isA(.table) then do
    self~yamlPath = ""
    self~loadRaw(source)
    return
  end
  self~yamlPath = source
  raw = .Yaml~new~parseFile(source)
  self~loadRaw(raw)

::method loadRaw private
  use arg raw
  if \raw~isA(.table) then raise syntax 93.900 additional("Table YAML root must be a mapping")

  self~name = raw["name"]
  if self~name == .nil then raise syntax 93.900 additional("Table YAML requires name")

  generation = raw["generation"]
  if generation == .nil then generation = 0
  self~generation = generation
  self~rowCount = raw["rowCount"]

  defaultTextMode = raw["textMode"]
  if defaultTextMode == .nil then defaultTextMode = "CLASSIC"
  self~defaultTextMode = defaultTextMode~string~translate
  if self~defaultTextMode \= "CLASSIC" & self~defaultTextMode \= "UNICODE" then ,
    raise syntax 93.900 additional("Table textMode must be CLASSIC or UNICODE")

  storage = raw["storage"]
  if storage == .nil then storage = .table~new
  separator = storage["separator"]
  if separator == .nil then separator = ","
  self~delimiterDefinition = .DelimiterDefinition~new(separator)

  header = storage["header"]
  if header == .nil then header = .true
  self~header = header

  qualifier = storage["qualifier"]
  if qualifier == .nil then qualifier = '"'
  self~qualifier = qualifier~string

  nullToken = storage["nullToken"]
  if nullToken == .nil then nullToken = "\\N"
  self~nullToken = nullToken~string
  escapes = storage["escapes"]
  self~escapes = .false
  if escapes \== .nil then self~escapes = (escapes == .true | escapes~string~translate = "TRUE" | escapes~string = "1")

  tombstoneHex = storage["tombstoneHex"]
  if tombstoneHex == .nil then tombstoneHex = "FD"
  tombstoneHex = tombstoneHex~string~translate
  if tombstoneHex~length \= 2 | \datatype(tombstoneHex, "X") then raise syntax 93.900 additional("storage.tombstoneHex must be exactly one hexadecimal byte")
  tombstoneByte = x2c(tombstoneHex)
  if tombstoneByte = self~delimiterDefinition~resolved then raise syntax 93.900 additional("Tombstone byte may not equal table delimiter")
  if tombstoneByte = self~qualifier then raise syntax 93.900 additional("Tombstone byte may not equal CSV qualifier")
  if tombstoneByte = x2c("0A") | tombstoneByte = x2c("0D") then raise syntax 93.900 additional("Tombstone byte may not be a line terminator")
  self~tombstoneHex = tombstoneHex
  self~tombstoneByte = tombstoneByte

  tombstoneThresholdBytes = storage["tombstoneThresholdBytes"]
  if tombstoneThresholdBytes == .nil then tombstoneThresholdBytes = 65536
  if \datatype(tombstoneThresholdBytes~string, "W") then raise syntax 93.900 additional("storage.tombstoneThresholdBytes must be a non-negative integer")
  if tombstoneThresholdBytes < 0 then raise syntax 93.900 additional("storage.tombstoneThresholdBytes must be a non-negative integer")
  self~tombstoneThresholdBytes = tombstoneThresholdBytes

  cols = raw["columns"]
  if cols == .nil then raise syntax 93.900 additional("Table YAML requires columns sequence")
  if \cols~isA(.array) then raise syntax 93.900 additional("Table YAML requires columns sequence")

  self~columns = .array~new
  self~columnNames = .array~new
  self~primaryKey = .array~new
  self~uniqueConstraints = .array~new
  self~foreignKeys = .array~new

  do c over cols
    if \c~isA(.table) then raise syntax 93.900 additional("Column definition must be a mapping")
    n = c["name"]
    if n == .nil then raise syntax 93.900 additional("Column requires name")
    t = c["type"]
    if t == .nil then t = "VARCHAR"
    nullable = c["nullable"]
    if nullable == .nil then nullable = .true
    unique = c["unique"]
    if unique == .nil then unique = .false
    pk = c["primaryKey"]
    if pk == .nil then pk = .false
    textMode = c["textMode"]
    if textMode == .nil then textMode = self~defaultTextMode
    col = .DatabaseColumn~new(n, t, nullable, unique, pk, textMode)
    if c["length"] \== .nil then if datatype(c["length"], "W") then col~length = c["length"] + 0
    if c["fixed"] \== .nil then col~fixed = (c["fixed"] == .true | c["fixed"]~string~translate = "TRUE" | c["fixed"]~string = "1")
    if c["padded"] \== .nil then col~padded = (c["padded"] == .true | c["padded"]~string~translate = "TRUE" | c["padded"]~string = "1")
    if c["caseless"] \== .nil then col~caseless = (c["caseless"] == .true | c["caseless"]~string~translate = "TRUE" | c["caseless"]~string = "1")
    if c["precision"] \== .nil then if datatype(c["precision"], "W") then col~precision = c["precision"] + 0
    if c["scale"] \== .nil then if datatype(c["scale"], "W") then col~scale = c["scale"] + 0
    if c["default"] \== .nil then col~default = c["default"]~string~decodeBase64; if c["checks"] \== .nil then do; col~checks = .array~new; do x over c["checks"]~string~makeArray(" "); col~checks~append(x~decodeBase64); end; end
    self~columns~append(col)
    self~columnNames~append(col~name)
    if pk then self~primaryKey~append(col~name)
    if unique then do
      u = .array~new
      u~append(col~name)
      self~uniqueConstraints~append(u)
    end
  end

  rawPk = raw["primaryKey"]
  if rawPk \== .nil then do
    self~primaryKey = self~normalizeConstraint(rawPk)
  end

  rawUnique = raw["unique"]
  if rawUnique \== .nil then do
    if rawUnique~isA(.array) then do
      do u over rawUnique
        self~uniqueConstraints~append(self~normalizeConstraint(u))
      end
    end
    else self~uniqueConstraints~append(self~normalizeConstraint(rawUnique))
  end

  rawFks = raw["foreignKeys"]
  if rawFks \== .nil then do
    if \rawFks~isA(.array) then raise syntax 93.900 additional("foreignKeys must be a sequence")
    do fkRaw over rawFks
      if \fkRaw~isA(.table) then raise syntax 93.900 additional("Foreign key definition must be a mapping")
      fk = .DatabaseForeignKeyDefinition~new(fkRaw["column"], fkRaw["referencesTable"], fkRaw["referencesColumn"], fkRaw["onDelete"], fkRaw["onUpdate"])
      if self~canonicalColumn(fk~column) == .nil then raise syntax 93.900 additional("Foreign key references unknown child column:" fk~column)
      self~foreignKeys~append(fk)
    end
  end

  do pkName over self~primaryKey
    col = self~column(pkName)
    if col == .nil then raise syntax 93.900 additional("Primary key references unknown column:" pkName)
    col~primaryKey = .true
    col~nullable = .false
  end

::method normalizeConstraint private
  use arg value
  out = .array~new
  if value~isA(.array) then do
    do item over value
      canonical = self~canonicalColumn(item)
      if canonical == .nil then raise syntax 93.900 additional("Constraint references unknown column:" item)
      out~append(canonical)
    end
  end
  else do
    canonical = self~canonicalColumn(value)
    if canonical == .nil then raise syntax 93.900 additional("Constraint references unknown column:" value)
    out~append(canonical)
  end
  return out

::method hasColumn
  use arg wanted
  do n over self~columnNames
    if n~caselessEquals(wanted~string) then return .true
  end
  return .false

::method canonicalColumn
  use arg wanted
  do n over self~columnNames
    if n~caselessEquals(wanted~string) then return n
  end
  return .nil

::method column
  use arg wanted
  canonical = self~canonicalColumn(wanted)
  if canonical == .nil then return .nil
  do c over self~columns
    if c~name == canonical then return c
  end
  return .nil

::method coerceRow
  use arg row
  out = .DatabaseRow~new
  do key over row~values
    canonical = self~canonicalColumn(key)
    if canonical == .nil then raise syntax 93.900 additional("Unknown column:" key)
    col = self~column(canonical)
    out[canonical] = col~coerce(row[key])
  end
  do col over self~columns
    if out[col~name] == .nil then do
      if \col~nullable then raise syntax 93.900 additional("NOT NULL constraint failed:" col~name)
    end
  end
  self~requireChecks(out); return out

::method requireChecks                       /* dev23: a row that a CHECK calls false is refused; unknown is not false */
  expose checkers
  use strict arg row
  if \var("checkers") then do; checkers = .array~new; do c over self~columns; if c~checks \== .nil then do x over c~checks; checkers~append(.DatabaseCheck~new(self, x)); end; end; end
  do x over checkers; if \x~holds(row) then raise syntax 93.900 additional("CHECK constraint failed:" x~text); end

::class DatabaseRow public
::attribute values
::attribute rawValues
::attribute typeNames

::method init
  use arg values = .nil, rawValues = .nil, typeNames = .nil
  if values == .nil then values = .table~new
  if rawValues == .nil then rawValues = values~copy
  if typeNames == .nil then typeNames = .table~new
  self~values = values
  self~rawValues = rawValues
  self~typeNames = typeNames

::method "[]"
  use arg name
  return self~values[name]

::method "[]="
  use arg value, name
  self~values[name] = value
  if self~rawValues[name] == .nil then self~rawValues[name] = value
  return value

::method at
  use arg name
  return self~values[name]

::method rawAt
  use arg name
  return self~rawValues[name]

::method valueAt
  use arg name
  typeName = self~typeNames[name]
  if typeName == .nil then typeName = "UNKNOWN"
  return .DatabaseValue~new(self~rawValues[name], self~values[name], typeName)

::method asDirectory
  use arg metadata = .nil
  return .DatabaseBulkMaterializer~rowDirectory(self, metadata)

::method asJsonDirectory
  use arg metadata = .nil
  return .DatabaseBulkMaterializer~rowJsonDirectory(self, metadata)

::method copy
  return .DatabaseRow~new(self~values~copy, self~rawValues~copy, self~typeNames~copy)

/*
 * One-pass result materialisation shared by FILE/JSON/native adapters and by
 * the PostgreSQL/MySQL producer contract.  The conversion preserves database
 * type meaning at the JSON boundary rather than asking the JSON package to
 * guess from a Rexx string.
 */
::class DatabaseBulkMaterializer public

::method directories class
  use arg rows, metadata = .nil
  out = .array~new(rows~items)
  do row over rows
    out~append(self~rowDirectory(row, metadata))
  end
  return out

::method jsonDirectories class
  use arg rows, metadata = .nil
  out = .array~new(rows~items)
  do row over rows
    out~append(self~rowJsonDirectory(row, metadata))
  end
  return out

::method json class
  use arg rows, metadata = .nil
  return .json~toJSON(self~jsonDirectories(rows, metadata))

::method rowDirectory class
  use arg row, metadata = .nil
  out = .directory~new
  names = self~columnNames(row, metadata)
  do name over names
    out[name] = self~rowValue(row, name)
  end
  return out

::method rowJsonDirectory class
  use arg row, metadata = .nil
  out = .directory~new
  names = self~columnNames(row, metadata)
  do name over names
    typeName = self~typeName(row, metadata, name)
    out[name] = self~jsonValue(self~rowValue(row, name), typeName)
  end
  return out

::method rowValue class private
  use arg row, name
  if row~hasMethod("[]") then return row[name]
  if row~hasMethod("valueAt") then return row~valueAt(name)
  return .nil

::method columnNames class private
  use arg row, metadata = .nil
  out = .array~new
  if row~hasMethod("columnNames") then do
    if row~columnNames~items > 0 then return row~columnNames
  end
  if metadata \== .nil then do
    if metadata~hasMethod("columns") then do
      do column over metadata~columns
        if column~hasMethod("name") then out~append(column~name)
      end
      if out~items > 0 then return out
    end
  end
  if row~hasMethod("values") then do
    supplier = row~values~supplier
    do while supplier~available
      out~append(supplier~index)
      supplier~next
    end
  end
  return out

::method typeName class private
  use arg row, metadata, name
  if row~hasMethod("typeNames") then do
    rowType = row~typeNames[name]
    if rowType \== .nil then return rowType~string~translate
  end
  if metadata \== .nil then do
    if metadata~hasMethod("columns") then do
      do column over metadata~columns
        if column~hasMethod("name") then do
          if column~name~string~caselessEquals(name~string) then do
            if column~hasMethod("commonType") then return column~commonType~string~translate
            if column~hasMethod("databaseType") then return column~databaseType~string~translate
            if column~hasMethod("nativeType") then return column~nativeType~string~translate
            if column~hasMethod("engineType") then return column~engineType~string~translate
          end
        end
      end
    end
  end
  return .DatabaseType~UNKNOWN

::method jsonValue class
  use arg value, typeName = .nil
  if value == .nil then return .nil
  if typeName == .nil then typeName = .DatabaseType~UNKNOWN
  t = typeName~string~translate
  if t~startsWith("INVALID:") then t = t~substr(9)
  select
    when t = .DatabaseType~NULL then return .nil
    when t = .DatabaseType~BOOLEAN then do
      u = value~string~strip~translate
      if u = "TRUE" | u = "1" then return .json~true
      if u = "FALSE" | u = "0" then return .json~false
      return .JsonString~new(value~string)
    end
    when t = .DatabaseType~INTEGER then do
      if .NoSQLIntegerSupport~isInteger(value~string) then return value~string
      return .JsonString~new(value~string)
    end
    when t = .DatabaseType~DECIMAL then do
      if datatype(value~string, "N") then return value~string
      return .JsonString~new(value~string)
    end
    when t = .DatabaseType~VARCHAR then return .JsonString~new(value~string)
    when t = "TEXT" then return .JsonString~new(value~string)
    when t = .DatabaseType~DATE then return .JsonString~new(value~string)
    when t = .DatabaseType~DATETIME then return .JsonString~new(value~string)
    when t = .DatabaseType~BLOB then return .JsonString~new(value~string)
    when t = .DatabaseType~GEOMETRY then do
      if value~hasMethod("makeJSON") then return value
      return .JsonString~new(value~string)
    end
    otherwise do
      if value~isA(.Array) | value~isA(.Directory) | value~isA(.Table) then return value
      return .JsonString~new(value~string)
    end
  end

::class SQLPredicate public
::method evaluate abstract

::class SQLValueExpression public
::method evaluate abstract

::class SQLColumnValueExpression subclass SQLValueExpression public
::attribute reference
::method init
  use arg reference
  self~reference = reference
::method evaluate
  use arg row, definition
  canonical = definition~canonicalColumn(self~reference)
  if canonical == .nil then raise syntax 93.900 additional("Unknown column:" self~reference)
  return row[canonical]

::class SQLLiteralValueExpression subclass SQLValueExpression public
::attribute value
::method init
  use arg value
  self~value = value
::method evaluate
  use arg row, definition
  return self~value

::class SQLConcatValueExpression subclass SQLValueExpression public
::attribute left
::attribute right
::method init
  use arg left, right
  self~left = left
  self~right = right
::method evaluate
  use arg row, definition
  leftValue = self~left~evaluate(row, definition)
  rightValue = self~right~evaluate(row, definition)
  if leftValue == .nil | rightValue == .nil then return .nil
  if .NoSQLUnicodeSupport~isUnicodeValue(leftValue) then ,
    return .NoSQLUnicodeSupport~text(.NoSQLUnicodeSupport~raw(leftValue) || .NoSQLUnicodeSupport~raw(rightValue))
  if .NoSQLUnicodeSupport~isUnicodeValue(rightValue) then ,
    return .NoSQLUnicodeSupport~text(.NoSQLUnicodeSupport~raw(leftValue) || .NoSQLUnicodeSupport~raw(rightValue))
  return leftValue~string || rightValue~string

/* dev19: a + b, a - b, a * b, a / b in a predicate (WHERE Qty * Price > 100).  It is a kind of the joined
   expression, so that every place that walks the two sides of one walks these too. */
::class SQLArithmeticValueExpression subclass SQLConcatValueExpression public
::attribute operator
::method init
  use arg left, operator, right
  self~init:super(left, right)
  self~operator = operator
::method evaluate
  use arg row, definition
  l = self~left~evaluate(row, definition)
  r = self~right~evaluate(row, definition)
  if l == .nil | r == .nil then return .nil
  l = l~string~strip; r = r~string~strip
  if \datatype(l, "N") then raise syntax 93.900 additional("Arithmetic on a value that is no number:" l)
  if \datatype(r, "N") then raise syntax 93.900 additional("Arithmetic on a value that is no number:" r)
  op = self~operator
  if op == "+" then return l + r
  if op == "-" then return l - r
  if op == "*" then return l * r
  if r = 0 then raise syntax 93.900 additional("Division by zero")
  return sqlQuotient(l, r)

::class SQLCastValueExpression subclass SQLValueExpression public
::attribute child
::attribute targetType
::method init
  use arg child, targetType
  self~child = child
  self~targetType = targetType~translate
::method evaluate
  use arg row, definition
  value = self~child~evaluate(row, definition)
  if value == .nil then return .nil
  if self~targetType = "VARCHAR" then do
    if .NoSQLUnicodeSupport~isUnicodeValue(value) then return value
    return value~string
  end
  raise syntax 93.900 additional("Unsupported CAST target:" self~targetType)

::class SQLFunctionValueExpression subclass SQLValueExpression public
::attribute functionName
::attribute arguments
::method init
  use arg functionName, arguments
  self~functionName = functionName~translate
  self~arguments = arguments
::method evaluate
  use arg row, definition
  name = self~functionName
  if name = "UPPER" then do
    if self~arguments~items \= 1 then raise syntax 93.900 additional("UPPER requires one argument")
    value = self~arguments[1]~evaluate(row, definition)
    if value == .nil then return .nil
    if .NoSQLUnicodeSupport~isUnicodeValue(value) then return value~upper
    return value~string~translate
  end
  if name = "LOWER" then do
    if self~arguments~items \= 1 then raise syntax 93.900 additional("LOWER requires one argument")
    value = self~arguments[1]~evaluate(row, definition)
    if value == .nil then return .nil
    if .NoSQLUnicodeSupport~isUnicodeValue(value) then return value~lower
    return translate(value~string, "abcdefghijklmnopqrstuvwxyz", "ABCDEFGHIJKLMNOPQRSTUVWXYZ")
  end
  if name = "SUBSTR" then do
    if self~arguments~items < 2 | self~arguments~items > 3 then raise syntax 93.900 additional("SUBSTR requires two or three arguments")
    value = self~arguments[1]~evaluate(row, definition)
    if value == .nil then return .nil
    start = self~arguments[2]~evaluate(row, definition)
    if \datatype(start~string, "W") then raise syntax 93.900 additional("SUBSTR start must be integer")
    if self~arguments~items = 2 then do
      if .NoSQLUnicodeSupport~isUnicodeValue(value) then return value~substr(start)
      return value~string~substr(start)
    end
    length = self~arguments[3]~evaluate(row, definition)
    if \datatype(length~string, "W") then raise syntax 93.900 additional("SUBSTR length must be integer")
    if .NoSQLUnicodeSupport~isUnicodeValue(value) then return value~substr(start, length)
    return value~string~substr(start, length)
  end
  if name = "CHAR_LENGTH" | name = "CHARACTER_LENGTH" then do
    if self~arguments~items \= 1 then raise syntax 93.900 additional(name "requires one argument")
    value = self~arguments[1]~evaluate(row, definition)
    return .NoSQLUnicodeSupport~characterLength(value)
  end
  if name = "OCTET_LENGTH" then do
    if self~arguments~items \= 1 then raise syntax 93.900 additional("OCTET_LENGTH requires one argument")
    value = self~arguments[1]~evaluate(row, definition)
    return .NoSQLUnicodeSupport~octetLength(value)
  end
  if name = "ST_SRID" | name = "ST_GEOMETRYTYPE" | name = "ST_X" | name = "ST_Y" then do
    if self~arguments~items \= 1 then raise syntax 93.900 additional(name "requires one argument")
    value = self~arguments[1]~evaluate(row, definition)
    if value == .nil then return .nil
    select
      when name = "ST_SRID" then return .NoSQLSpatialSupport~srid(value)
      when name = "ST_GEOMETRYTYPE" then return .NoSQLSpatialSupport~geometryType(value)
      when name = "ST_X" then return .NoSQLSpatialSupport~x(value)
      when name = "ST_Y" then return .NoSQLSpatialSupport~y(value)
      otherwise nop
    end
  end
  if name = "ST_WITHIN" | name = "ST_INTERSECTS" then do
    if self~arguments~items \= 2 then raise syntax 93.900 additional(name "requires two arguments")
    left = self~arguments[1]~evaluate(row, definition)
    right = self~arguments[2]~evaluate(row, definition)
    if left == .nil | right == .nil then return .nil
    if name = "ST_WITHIN" then do
      if .NoSQLSpatialSupport~within(left, right) then return "TRUE"
      return "FALSE"
    end
    if .NoSQLSpatialSupport~intersects(left, right) then return "TRUE"
    return "FALSE"
  end
  if wordpos(name, "TRIM LTRIM RTRIM CONCAT LEFT RIGHT LENGTH") > 0 then if \.SQLFunctionRegistry~has(name) then do      /* dev16: as in the list of SELECT since dev14 */
    given = .array~new
    do argument over self~arguments
      given~append(argument~evaluate(row, definition))
    end
    return sqlTextFunctionValue(name, given)
  end
  if .SQLFunctionRegistry~has(name) then do      /* v0.94 */
    values = .array~new(self~arguments~items)
    references = .array~new(self~arguments~items)
    do i = 1 to self~arguments~items
      values[i] = self~arguments[i]~evaluate(row, definition)
      references[i] = .nil
      if self~arguments[i]~isA(.SQLColumnValueExpression) then references[i] = self~arguments[i]~reference
    end
    return .SQLFunctionRegistry~call(name, values, references)
  end
  raise syntax 93.900 additional("Unsupported SQL function:" name)

/*
 * v0.94: scalar functions that another package provides.
 *
 * A provider registers a name and answers sqlFunction(name, values, references):
 * the values of the arguments, and for each the column it was read from, with
 * its alias if the statement joins tables, or .nil for any other expression. The name may have a schema, "DB2TX.CONTAINS".
 * A registered function can stand wherever UPPER can: WHERE, ON, the select
 * list, ORDER BY by its alias. A built-in name cannot be taken. The registry is
 * one for the process, as the built-in functions are; NoSQLServer itself knows
 * nothing of any provider. Architecture: Tom Dyer. Code: Claude (Opus 5.6).
 */
::class SQLFunctionRegistry public
::constant BUILTIN "UPPER LOWER SUBSTR CHAR_LENGTH CHARACTER_LENGTH OCTET_LENGTH ST_SRID ST_GEOMETRYTYPE ST_X ST_Y ST_WITHIN ST_INTERSECTS CAST COALESCE NULLIF CASE COUNT SUM AVG MIN MAX SELECT EXISTS NOT IN"
::method module_version class
  return .NoSQLServerBuild~RELEASE
::method module_lastChanged class
  return "2026-12-27"
::method init class
  expose providers low high
  providers = .StringTable~new
  low = .StringTable~new
  high = .StringTable~new
::method register class guarded
  expose providers low high
  use strict arg name, provider, minimum = 0, maximum = (minimum)
  name = name~upper
  if wordpos(name, self~BUILTIN) > 0 then raise syntax 93.900 additional("SQL function" name "is built in and cannot be replaced")
  if \datatype(name~changeStr(".", "")~changeStr("_", ""), "A") then raise syntax 93.900 additional("Not a name for a SQL function:" name)
  if \provider~hasMethod("SQLFUNCTION") then raise syntax 93.900 additional("The provider of" name "has no method sqlFunction")
  providers[name] = provider
  low[name] = minimum
  high[name] = maximum
  return provider
::method unregister class guarded
  expose providers low high
  use strict arg name
  low~remove(name~upper)
  high~remove(name~upper)
  return providers~remove(name~upper)
::method has class unguarded
  expose providers
  use strict arg name
  return providers~hasIndex(name~upper)
::method names class
  expose providers
  return providers~allIndexes~sort
::method call class unguarded
  expose providers low high
  use strict arg name, values, references
  name = name~upper
  provider = providers[name]
  if provider == .nil then raise syntax 93.900 additional("Unsupported SQL function:" name)
  if values~items < low[name] | values~items > high[name] then do
    wanted = low[name]
    if high[name] \= low[name] then wanted = low[name] "to" high[name]
    raise syntax 93.900 additional(name "requires" wanted "arguments, not" values~items)
  end
  return provider~sqlFunction(name, values, references)

/* The index path (dev9). Which rows can make this predicate true, as far as a provider with an index of its
   own can say: an array of rowids, or .nil for "read them all". It may name too many rows, never too few:
   the engine evaluates the whole predicate on each row it reads. Only what stands under AND is asked;
   under OR and NOT a row could be right for another reason. A provider takes part by having the method
     sqlRowids(name, engine, tableName, columnName, values, operator, wanted)
   for  name(column, values[2], ...) operator wanted ; values[1] is .nil, the others are literals. */
::method rowids class unguarded
  use strict arg engine, table, predicate
  if predicate~isA(.SQLLogicalPredicate) then do
    if predicate~operator \== "AND" then return .nil
    one = self~rowids(engine, table, predicate~left)
    two = self~rowids(engine, table, predicate~right)
    if one == .nil then return two
    if two == .nil then return one
    if two~items < one~items then return two
    return one
  end
  if \predicate~isA(.SQLExpressionComparisonPredicate) then return .nil
  call_ = predicate~leftExpression
  other = predicate~rightExpression
  operator = predicate~operator
  if \call_~isA(.SQLFunctionValueExpression) then do
    call_ = predicate~rightExpression
    other = predicate~leftExpression
    operator = operator~translate("><", "<>")
    if operator == "><" then operator = "<>"
  end
  if \call_~isA(.SQLFunctionValueExpression) | \other~isA(.SQLLiteralValueExpression) then return .nil
  return self~providerRowids(engine, table, call_, operator, other~value)
::method providerRowids class unguarded private
  expose providers low high
  use strict arg engine, table, call_, operator, wanted
  name = call_~functionName
  provider = providers[name]
  if provider == .nil then return .nil
  if \provider~hasMethod("SQLROWIDS") then return .nil
  arguments = call_~arguments
  if arguments~items = 0 | arguments~items < low[name] | arguments~items > high[name] then return .nil
  if \arguments[1]~isA(.SQLColumnValueExpression) then return .nil
  column = table~definition~canonicalColumn(arguments[1]~reference)
  if column == .nil then return .nil
  values = .array~of(.nil)
  do i = 2 to arguments~items
    if \arguments[i]~isA(.SQLLiteralValueExpression) then return .nil
    values[i] = arguments[i]~value
  end
  /* whatever goes wrong here goes wrong again in the scan, which reports it as it always did */
  signal on syntax name readThemAll
  return provider~sqlRowids(name, engine, table~definition~name, column, values, operator, wanted)
readThemAll:
  return .nil

::class SQLExpressionComparisonPredicate subclass SQLPredicate public
::attribute leftExpression
::attribute operator
::attribute rightExpression
::method init
  use arg leftExpression, operator, rightExpression
  self~leftExpression = leftExpression
  self~operator = operator
  self~rightExpression = rightExpression
::method evaluate
  use arg row, definition
  left = self~leftExpression~evaluate(row, definition)
  right = self~rightExpression~evaluate(row, definition)
  if left == .nil | right == .nil then return .nil
  op = self~operator
  if .NoSQLUnicodeSupport~isUnicodeValue(left) then return .NoSQLUnicodeSupport~compare(left, op, right)
  if .NoSQLUnicodeSupport~isUnicodeValue(right) then return .NoSQLUnicodeSupport~compare(left, op, right)
  if datatype(left~string, "N") & datatype(right~string, "N") & sqlTextColumn(self~leftExpression, definition) == .nil & sqlTextColumn(self~rightExpression, definition) == .nil then do      /* dev23: '1' and '1.0' of two columns of texts were equal */
    select
      when op = "=" then return left = right
      when op = "<>" | op = "!=" then return left \= right
      when op = "<" then return left < right
      when op = "<=" then return left <= right
      when op = ">" then return left > right
      when op = ">=" then return left >= right
      otherwise return .false
    end
  end
  l = left~string
  r = right~string
  if self~isFixedColumn(self~leftExpression, definition) | self~isFixedColumn(self~rightExpression, definition) then do      /* dev16: a CHAR column on either side compares without its filling blanks: 'AB' = C */
    l = l~strip("T")
    r = r~strip("T")
  end
  if sqlCaselessExpression(self~leftExpression, definition) | sqlCaselessExpression(self~rightExpression, definition) then do      /* dev19 */
    l = l~upper
    r = r~upper
  end
  select
    when op = "=" then return l == r
    when op = "<>" | op = "!=" then return l \== r
    when op = "<" then return l << r
    when op = "<=" then return l <<= r
    when op = ">" then return l >> r
    when op = ">=" then return l >>= r
    otherwise return .false
  end

::method isFixedColumn private
  use arg expression, definition
  if \expression~isA(.SQLColumnValueExpression) then return .false
  signal on syntax name no
  name = expression~reference
  if definition~hasMethod("RESOLVE") then do
    resolved = definition~resolve(name)
    if resolved == .nil then return .false
    return resolved["column"]~fixed == .true | resolved["column"]~padded == .true
  end
  c = definition~canonicalColumn(name~substr(name~lastPos(".") + 1))
  if c == .nil then return .false
  return definition~column(c)~fixed == .true | definition~column(c)~padded == .true
no:
  return .false

::class SQLLikePredicate subclass SQLPredicate public
::attribute valueExpression
::attribute patternExpression
::method init
  use arg valueExpression, patternExpression
  self~valueExpression = valueExpression
  self~patternExpression = patternExpression
::method evaluate
  use arg row, definition
  value = self~valueExpression~evaluate(row, definition)
  pattern = self~patternExpression~evaluate(row, definition)
  if value == .nil | pattern == .nil then return .nil
  if .NoSQLUnicodeSupport~isUnicodeValue(value) then do
    value = .NoSQLUnicodeSupport~text(value)
    pattern = .NoSQLUnicodeSupport~text(pattern)
  end
  else if .NoSQLUnicodeSupport~isUnicodeValue(pattern) then do
    value = .NoSQLUnicodeSupport~text(value)
    pattern = .NoSQLUnicodeSupport~text(pattern)
  end
  else do
    value = value~string
    pattern = pattern~string
    if sqlCaselessExpression(self~valueExpression, definition) then do      /* dev19: LIKE on a caseless column */
      value = value~upper
      pattern = pattern~upper
    end
  end
  return self~matches(value, pattern, 1, 1)
::method matches private
  use arg text, pattern, textPos, patternPos
  if patternPos > pattern~length then return textPos > text~length
  p = pattern~substr(patternPos, 1)
  pRaw = p~string
  if .NoSQLUnicodeSupport~isUnicodeValue(p) then pRaw = p~makeString
  if pRaw = "%" then do
    if self~matches(text, pattern, textPos, patternPos + 1) then return .true
    if textPos <= text~length then return self~matches(text, pattern, textPos + 1, patternPos)
    return .false
  end
  if textPos > text~length then return .false
  if pRaw = "_" then return self~matches(text, pattern, textPos + 1, patternPos + 1)
  tc = text~substr(textPos, 1)
  if .NoSQLUnicodeSupport~isUnicodeValue(tc) then do
    if tc~makeString \= p~makeString then return .false
  end
  else if tc \= p then return .false
  return self~matches(text, pattern, textPos + 1, patternPos + 1)

::class SQLBetweenPredicate subclass SQLPredicate public
::attribute valueExpression
::attribute lowExpression
::attribute highExpression
::method init
  use arg valueExpression, lowExpression, highExpression
  self~valueExpression = valueExpression
  self~lowExpression = lowExpression
  self~highExpression = highExpression
::method evaluate
  use arg row, definition
  value = self~valueExpression~evaluate(row, definition)
  low = self~lowExpression~evaluate(row, definition)
  high = self~highExpression~evaluate(row, definition)
  if value == .nil | low == .nil | high == .nil then return .nil
  c = sqlTextColumn(self~valueExpression, definition); if c \== .nil then do; if \c~compare(value, ">=", low) then return .false; return c~compare(value, "<=", high); end      /* dev23: in a column of texts '10' is between '1' and '9' */
  if .NoSQLUnicodeSupport~isUnicodeValue(value) | .NoSQLUnicodeSupport~isUnicodeValue(low) | .NoSQLUnicodeSupport~isUnicodeValue(high) then do
    if \.NoSQLUnicodeSupport~compare(value, ">=", low) then return .false
    return .NoSQLUnicodeSupport~compare(value, "<=", high)
  end
  if datatype(value~string, "N") & datatype(low~string, "N") & datatype(high~string, "N") then return value >= low & value <= high
  text = value~string
  return text >>= low~string & text <<= high~string

::class SQLComparisonPredicate subclass SQLPredicate public
::attribute column
::attribute operator
::attribute value

::method init
  use arg column, operator, value
  self~column = column
  self~operator = operator
  self~value = value

::method evaluate
  use arg row, definition
  col = definition~column(self~column)
  if col == .nil then raise syntax 93.900 additional("Unknown column:" self~column)
  actual = row[col~name]
  if actual == .nil | self~value == .nil then return .nil
  return col~compare(actual, self~operator, self~value)

::class SQLColumnComparisonPredicate subclass SQLPredicate public
::attribute leftReference
::attribute operator
::attribute rightReference

::method init
  use arg leftReference, operator, rightReference
  self~leftReference = leftReference
  self~operator = operator
  self~rightReference = rightReference

::method evaluate
  use arg row, definition
  if \definition~hasMethod("RESOLVE") then do      /* dev16: one table, read by its own definition: WHERE A = B said that a TABLEDEFINITION does not understand RESOLVE */
    leftName = definition~canonicalColumn(self~leftReference~substr(self~leftReference~lastPos(".") + 1))
    rightName = definition~canonicalColumn(self~rightReference~substr(self~rightReference~lastPos(".") + 1))
    if leftName == .nil then raise syntax 93.900 additional("Unknown column:" self~leftReference)
    if rightName == .nil then raise syntax 93.900 additional("Unknown column:" self~rightReference)
    leftValue = row[leftName]
    rightValue = row[rightName]
    if leftValue == .nil | rightValue == .nil then return .nil
    leftColumn = definition~column(leftName)
    if definition~column(rightName)~fixed == .true & leftColumn~fixed \== .true then do      /* CHAR beside VARCHAR: without the blanks that fill the CHAR */
      rightValue = sqlExactText(rightValue)~strip("T")
      leftValue = sqlExactText(leftValue)~strip("T")
    end
    if definition~column(rightName)~caseless == .true & leftColumn~caseless \== .true then do      /* dev19: one of the two is caseless */
      rightValue = sqlUpperText(rightValue)
      leftValue = sqlUpperText(leftValue)
    end
    return leftColumn~compare(leftValue, self~operator, rightValue)
  end
  leftResolved = definition~resolve(self~leftReference)
  rightResolved = definition~resolve(self~rightReference)
  if leftResolved == .nil then raise syntax 93.900 additional("Unknown column:" self~leftReference)
  if rightResolved == .nil then raise syntax 93.900 additional("Unknown column:" self~rightReference)
  leftValue = row[leftResolved["physicalName"]]
  rightValue = row[rightResolved["physicalName"]]
  if leftValue == .nil | rightValue == .nil then return .nil
  if rightResolved["column"]~fixed == .true & leftResolved["column"]~fixed \== .true then do
    rightValue = sqlExactText(rightValue)~strip("T")
    leftValue = sqlExactText(leftValue)~strip("T")
  end
  if rightResolved["column"]~caseless == .true & leftResolved["column"]~caseless \== .true then do
    rightValue = sqlUpperText(rightValue)
    leftValue = sqlUpperText(leftValue)
  end
  return leftResolved["column"]~compare(leftValue, self~operator, rightValue)

::class SQLNullPredicate subclass SQLPredicate public
::attribute column
::attribute negate

::method init
  use arg column, negate = .false
  self~column = column
  self~negate = negate

::method evaluate
  use arg row, definition
  canonical = definition~canonicalColumn(self~column)
  if canonical == .nil then raise syntax 93.900 additional("Unknown column:" self~column)
  isNull = (row[canonical] == .nil)
  if self~negate then return \isNull
  return isNull

/* One row, exactly as it was read (dev14): every column has the same characters, and what was NULL is NULL.
   An UPDATE that computes its values finds the rows of a table without a primary key with it.  Nothing is
   coerced and nothing compared as a number, so '1' is not '1.0'. */
::class SQLExactRowPredicate subclass SQLPredicate public
::attribute wanted                         /* canonical column name -> text, or .nil */
::method init
  use arg wanted
  self~wanted = wanted
  self~nulls = .array~new
::method evaluate
  use arg row, definition
  do name over self~wanted~allIndexes
    if sqlExactText(row[name]) \== self~wanted[name] then return .false
  end
  do name over self~nulls
    if row[name] \== .nil then return .false
  end
  return .true
::attribute nulls
::routine sqlExactText public              /* the characters of a value, or .nil */
  use arg value
  if value == .nil then return .nil
  if .NoSQLUnicodeSupport~isUnicodeValue(value) then return .NoSQLUnicodeSupport~raw(value)
  return value~string

/* What a computed UPDATE is, for the engine that changes all rows in one pass (dev15): it asks valuesFor for each row. */
::class SQLComputedUpdate public
::attribute sql
::attribute definition
::attribute relation
::attribute whereText
::attribute assignments
::attribute failure
::method init
  use arg sql, definition, relation, whereText, assignments
  self~sql = sql; self~definition = definition; self~relation = relation
  self~whereText = whereText; self~assignments = assignments; self~failure = .nil
::method valuesFor                           /* .nil: this row stays.  A failure stops the pass: nothing is written */
  use arg row
  values = self~sql~computedRowValues(self, row)
  if self~failure \== .nil then raise syntax 93.900 additional("UPDATE stopped:" self~failure~message)
  return values

/* TRIM, LTRIM, RTRIM, CONCAT, LEFT, RIGHT, LENGTH of values that are there already (dev16, for WHERE). */
::routine sqlTextFunctionValue public
  use arg name, given
  wanted = 1
  if name = "LEFT" | name = "RIGHT" then wanted = 2
  if name = "CONCAT" then do; if given~items < 2 then raise syntax 93.900 additional("CONCAT requires two or more arguments"); end
  else if given~items \= wanted then raise syntax 93.900 additional(name "requires" wanted "argument(s)")
  do one over given
    if one == .nil then return .nil
  end
  if name = "LENGTH" then return .NoSQLUnicodeSupport~characterLength(given[1])
  texts = .array~new
  unicode = .false
  do one over given
    if .NoSQLUnicodeSupport~isUnicodeValue(one) then do; unicode = .true; texts~append(.NoSQLUnicodeSupport~raw(one)); end
    else texts~append(one~string)
  end
  select
    when name = "CONCAT" then do; value = ""; do one over texts; value = value || one; end; end
    when name = "TRIM" then value = texts[1]~strip
    when name = "LTRIM" then value = texts[1]~strip("L")
    when name = "RTRIM" then value = texts[1]~strip("T")
    otherwise do
      if \datatype(texts[2], "W") then raise syntax 93.900 additional(name "requires a whole number")
      if texts[2] < 0 then raise syntax 93.900 additional(name "requires a number that is not negative")
      if unicode then do
        whole = .NoSQLUnicodeSupport~text(texts[1])
        if name = "LEFT" then return whole~substr(1, texts[2])
        return whole~substr(max(1, .NoSQLUnicodeSupport~characterLength(whole) - texts[2] + 1))
      end
      if name = "LEFT" then value = texts[1]~left(min(texts[2], texts[1]~length))
      else value = texts[1]~right(min(texts[2], texts[1]~length))
    end
  end
  if unicode then return .NoSQLUnicodeSupport~text(value)
  return value

/* No columns (dev14): the values of an INSERT are computed without a row, so a name in them is no column. */
::class SQLNoColumns public
::method resolve
  return .nil
::method canonicalColumn
  return .nil
::method column
  return .nil

::class SQLLogicalPredicate subclass SQLPredicate public
::attribute operator
::attribute left
::attribute right

::method init
  use arg operator, left, right
  self~operator = operator~translate
  self~left = left
  self~right = right

::method evaluate
  /* Three-valued logic (dev8): .true, .false, or .nil for UNKNOWN.
     Callers that filter rows must test == .true; UNKNOWN does not pass. */
  use arg row, definition
  leftValue = self~left~evaluate(row, definition)
  if self~operator = "AND" then do
    if leftValue == .false then return .false
    rightValue = self~right~evaluate(row, definition)
    if rightValue == .false then return .false
    if leftValue == .nil | rightValue == .nil then return .nil
    return .true
  end
  if self~operator = "OR" then do
    if leftValue == .true then return .true
    rightValue = self~right~evaluate(row, definition)
    if rightValue == .true then return .true
    if leftValue == .nil | rightValue == .nil then return .nil
    return .false
  end
  raise syntax 93.900 additional("Invalid logical predicate:" self~operator)

::class SQLNotPredicate subclass SQLPredicate public
::attribute child
::method init
  use arg child
  self~child = child
::method evaluate
  use arg row, definition
  value = self~child~evaluate(row, definition)
  if value == .nil then return .nil
  return \value

::class SQLInPredicate subclass SQLPredicate public
/* dev8: x [NOT] IN (item, ...) with SQL three-valued logic.
   TRUE if some item equals x; UNKNOWN (.nil) if none equals and x or
   any item is NULL; otherwise FALSE.  NOT IN is the 3VL negation, so
   a leading NOT (NOT x IN (...), NOT (x IN (...))) is handled by
   SQLNotPredicate above this class, never by rewriting the operand. */
::attribute leftExpression
::attribute items
::attribute negate
::method init
  use arg leftExpression, items, negate = .false
  self~leftExpression = leftExpression
  self~items = items
  self~negate = negate
::method evaluate
  use arg row, definition
  left = self~leftExpression~evaluate(row, definition)
  sawNull = (left == .nil)
  do item over self~items
    value = item~evaluate(row, definition)
    if value == .nil then sawNull = .true
    else if left \== .nil then do
      if self~equals(left, value, definition) then do
        if self~negate then return .false
        return .true
      end
    end
  end
  if sawNull then return .nil
  if self~negate then return .true
  return .false
::method equals private
  use arg left, right, definition
  /* Same equality the old textual expansion produced: a column on the
     left compares through its column type (coercion), anything else
     through the expression-comparison rules. */
  if self~leftExpression~isA(.SQLColumnValueExpression) then do
    col = definition~column(self~leftExpression~reference)
    if col \== .nil then return col~compare(left, "=", right)
  end
  if .NoSQLUnicodeSupport~isUnicodeValue(left) then return .NoSQLUnicodeSupport~compare(left, "=", right)
  if .NoSQLUnicodeSupport~isUnicodeValue(right) then return .NoSQLUnicodeSupport~compare(left, "=", right)
  if datatype(left~string, "N") & datatype(right~string, "N") then return left = right
  return left~string == right~string


::class SQLRelationDefinition public
::attribute leftDefinition
::attribute rightDefinition
::attribute leftAlias
::attribute rightAlias

::method init
  use arg leftDefinition, leftAlias = .nil, rightDefinition = .nil, rightAlias = .nil
  self~leftDefinition = leftDefinition
  self~rightDefinition = rightDefinition
  if leftAlias == .nil then leftAlias = leftDefinition~name
  self~leftAlias = leftAlias
  if rightDefinition \== .nil then do
    if rightAlias == .nil then rightAlias = rightDefinition~name
  end
  self~rightAlias = rightAlias

::method resolve
  use arg reference
  ref = reference~string~strip
  dot = ref~pos(".")
  if dot > 0 then do
    qualifier = ref~left(dot - 1)~strip
    columnName = ref~substr(dot + 1)~strip
    if self~matchesLeft(qualifier) then return self~resolvedFor(self~leftDefinition, columnName, self~leftDefinition~name)
    if self~rightDefinition \== .nil then do
      if self~matchesRight(qualifier) then return self~resolvedFor(self~rightDefinition, columnName, self~rightDefinition~name)
    end
    return .nil
  end

  leftColumn = self~leftDefinition~column(ref)
  rightColumn = .nil
  if self~rightDefinition \== .nil then rightColumn = self~rightDefinition~column(ref)
  if leftColumn \== .nil then do
    if rightColumn \== .nil then return .nil
    return self~resolvedFor(self~leftDefinition, ref, self~leftDefinition~name)
  end
  if rightColumn \== .nil then return self~resolvedFor(self~rightDefinition, ref, self~rightDefinition~name)
  return .nil

::method column
  use arg reference
  resolved = self~resolve(reference)
  if resolved == .nil then return .nil
  return resolved["column"]

::method canonicalColumn
  use arg reference
  resolved = self~resolve(reference)
  if resolved == .nil then return .nil
  return resolved["physicalName"]

::method sideFor
  use arg reference
  resolved = self~resolve(reference)
  if resolved == .nil then return ""
  return resolved["side"]

::method sourceColumn
  use arg reference
  resolved = self~resolve(reference)
  if resolved == .nil then return .nil
  return resolved["sourceColumn"]

::method matchesLeft private
  use arg qualifier
  if qualifier~caselessEquals(self~leftAlias) then return .true
  return qualifier~caselessEquals(self~leftDefinition~name)

::method matchesRight private
  use arg qualifier
  if qualifier~caselessEquals(self~rightAlias) then return .true
  return qualifier~caselessEquals(self~rightDefinition~name)

::method resolvedFor private
  use arg definition, wanted, tableName
  source = definition~column(wanted)
  if source == .nil then return .nil
  physicalName = source~name
  side = "LEFT"
  if self~rightDefinition \== .nil then do
    if definition == self~rightDefinition then side = "RIGHT"
    physicalName = tableName || "." || source~name
  end
  wrapper = .DatabaseColumn~new(physicalName, source~type, source~nullable, source~unique, source~primaryKey)
  wrapper~length = source~length
  wrapper~fixed = source~fixed
  wrapper~padded = source~padded
  wrapper~caseless = source~caseless
  wrapper~precision = source~precision
  wrapper~scale = source~scale
  out = .table~new
  out["column"] = wrapper
  out["physicalName"] = physicalName
  out["sourceColumn"] = source~name
  out["side"] = side
  return out

::class SQLVirtualDefinition public
::attribute name
::attribute columns
::attribute columnNames

::method init
  use arg name, names
  self~name = name
  self~columns = .array~new
  self~columnNames = .array~new
  do n over names
    col = .DatabaseColumn~new(n, "UNKNOWN", .true, .false, .false)
    self~columns~append(col)
    self~columnNames~append(n)
  end

::method column
  use arg wanted
  do col over self~columns
    if col~name~caselessEquals(wanted) then return col
  end
  return .nil

::class SQLDerivedRelationDefinition public
::attribute alias
::attribute names

::method init
  use arg alias, names
  self~alias = alias
  self~names = names

::method resolve
  use arg reference
  ref = reference~string~strip
  dot = ref~pos(".")
  if dot > 0 then do
    qualifier = ref~left(dot - 1)~strip
    wanted = ref~substr(dot + 1)~strip
    if \qualifier~caselessEquals(self~alias) then return .nil
  end
  else wanted = ref
  found = ""
  do name over self~names
    if name~caselessEquals(wanted) then do
      if found \= "" then return .nil
      found = name
    end
  end
  if found = "" then return .nil
  physicalName = self~alias || "." || found
  col = .DatabaseColumn~new(physicalName, "UNKNOWN", .true, .false, .false)
  out = .table~new
  out["column"] = col
  out["physicalName"] = physicalName
  out["sourceColumn"] = found
  out["alias"] = self~alias
  return out

::method column
  use arg reference
  resolved = self~resolve(reference)
  if resolved == .nil then return .nil
  return resolved["column"]

::method canonicalColumn
  use arg reference
  resolved = self~resolve(reference)
  if resolved == .nil then return .nil
  return resolved["physicalName"]

::class SQLMultiRelationDefinition public
::attribute relations

::method init
  use arg relations
  self~relations = relations

::method resolve
  use arg reference
  ref = reference~string~strip
  dot = ref~pos(".")
  if dot > 0 then do
    qualifier = ref~left(dot - 1)~strip
    columnName = ref~substr(dot + 1)~strip
    do entry over self~relations
      if qualifier~caselessEquals(entry["alias"]) then return self~resolvedFor(entry, columnName)
      if qualifier~caselessEquals(entry["definition"]~name) then return self~resolvedFor(entry, columnName)
    end
    return .nil
  end

  found = .nil
  do entry over self~relations
    source = entry["definition"]~column(ref)
    if source == .nil then iterate
    if found \== .nil then return .nil
    found = self~resolvedFor(entry, ref)
  end
  return found

::method column
  use arg reference
  resolved = self~resolve(reference)
  if resolved == .nil then return .nil
  return resolved["column"]

::method canonicalColumn
  use arg reference
  resolved = self~resolve(reference)
  if resolved == .nil then return .nil
  return resolved["physicalName"]

::method resolvedFor private
  use arg entry, wanted
  definition = entry["definition"]
  source = definition~column(wanted)
  if source == .nil then return .nil
  physicalName = definition~name || "." || source~name
  wrapper = .DatabaseColumn~new(physicalName, source~type, source~nullable, source~unique, source~primaryKey)
  wrapper~length = source~length
  wrapper~fixed = source~fixed
  wrapper~padded = source~padded
  wrapper~caseless = source~caseless
  wrapper~precision = source~precision
  wrapper~scale = source~scale
  out = .table~new
  out["column"] = wrapper
  out["physicalName"] = physicalName
  out["sourceColumn"] = source~name
  out["tableName"] = definition~name
  out["alias"] = entry["alias"]
  return out

::class SQLAliasRelationDefinition public
::attribute relations

::method init
  use arg relations
  self~relations = relations

::method resolve
  use arg reference
  ref = reference~string~strip
  dot = ref~pos(".")
  if dot > 0 then do
    qualifier = ref~left(dot - 1)~strip
    columnName = ref~substr(dot + 1)~strip
    found = .nil
    do entry over self~relations
      if qualifier~caselessEquals(entry["alias"]) then do
        if found \== .nil then return .nil
        found = self~resolvedFor(entry, columnName)
      end
    end
    return found
  end

  found = .nil
  do entry over self~relations
    source = entry["definition"]~column(ref)
    if source == .nil then iterate
    if found \== .nil then return .nil
    found = self~resolvedFor(entry, ref)
  end
  return found

::method column
  use arg reference
  resolved = self~resolve(reference)
  if resolved == .nil then return .nil
  return resolved["column"]

::method canonicalColumn
  use arg reference
  resolved = self~resolve(reference)
  if resolved == .nil then return .nil
  return resolved["physicalName"]

::method resolvedFor private
  use arg entry, wanted
  definition = entry["definition"]
  source = definition~column(wanted)
  if source == .nil then return .nil
  physicalName = entry["alias"] || "." || source~name
  wrapper = .DatabaseColumn~new(physicalName, source~type, source~nullable, source~unique, source~primaryKey)
  wrapper~length = source~length
  wrapper~fixed = source~fixed
  wrapper~padded = source~padded
  wrapper~caseless = source~caseless
  wrapper~precision = source~precision
  wrapper~scale = source~scale
  out = .table~new
  out["column"] = wrapper
  out["physicalName"] = physicalName
  out["sourceColumn"] = source~name
  out["tableName"] = definition~name
  out["alias"] = entry["alias"]
  return out

::class SQLSyntheticDefinition public
::attribute name
::attribute columns
::attribute columnNames
::method init
  use arg name, names
  self~name = name; self~columns = .array~new; self~columnNames = .array~new
  do n over names
    self~columns~append(.DatabaseColumn~new(n, "UNKNOWN", .true, .false, .false)); self~columnNames~append(n)
  end
::method column
  use arg wanted
  do c over self~columns
    if c~name~caselessEquals(wanted) then return c
  end
  return .nil

::method canonicalColumn
  use arg wanted
  c = self~column(wanted)
  if c == .nil then return .nil
  return c~name

::class SQLMaterializedTable public
::attribute definition
::attribute rows
::attribute generation

::method init
  use arg name, names, rows
  self~definition = .SQLSyntheticDefinition~new(name, names)
  self~rows = .array~new
  do row over rows
    self~rows~append(row~copy)
  end
  self~generation = 0

::method readRows
  out = .array~new
  do row over self~rows
    out~append(row~copy)
  end
  return out

::method rowCount
  return self~rows~items

::class SQLCTEEngineOverlay public
::attribute baseEngine
::attribute cteTables

::method init
  use arg baseEngine
  self~baseEngine = baseEngine
  self~cteTables = .table~new

::method registerCTE
  use arg name, table
  self~cteTables[name~translate] = table
  return .true

::method table
  use arg name
  t = self~cteTables[name~translate]
  if t \== .nil then return t
  return self~baseEngine~table(name)

::method tableRowCount
  use arg name
  t = self~table(name)
  if t == .nil then return .nil
  return t~rowCount

::method selectAll
  use arg name
  return self~selectWhere(name, .nil)

::method selectWhere
  use arg name, predicate
  t = self~cteTables[name~translate]
  if t == .nil then return self~baseEngine~selectWhere(name, predicate)
  rs = .DatabaseResult~new(.DatabaseOperationType~SELECT)
  allRows = t~readRows
  found = .array~new
  do row over allRows
    if predicate == .nil then found~append(row)
    else if predicate~evaluate(row, t~definition) == .true then found~append(row)
  end
  rs~rows = found
  rs~affectedRows = found~items
  rs~rowsScanned = allRows~items
  rs~accessPath = "CTE_SCAN"
  return rs

::method selectJoin
  use arg leftName,leftColumn,rightName,rightColumn
  if self~cteTables[leftName~translate] == .nil & self~cteTables[rightName~translate] == .nil then ,
    return self~baseEngine~selectJoin(leftName,leftColumn,rightName,rightColumn)
  return self~genericJoin(leftName,leftColumn,rightName,rightColumn)

::method selectJoinWithSidePredicate
  use arg leftName,leftColumn,rightName,rightColumn,side,predicate
  rs = self~selectJoin(leftName,leftColumn,rightName,rightColumn)
  if rs~status \= .Error~SUCCESS then return rs
  return rs

::method selectCrossJoin
  use arg leftName,rightName
  if self~cteTables[leftName~translate] == .nil & self~cteTables[rightName~translate] == .nil then ,
    return self~baseEngine~selectCrossJoin(leftName,rightName)
  rs=.DatabaseResult~new(.DatabaseOperationType~SELECT)
  left=self~table(leftName); right=self~table(rightName)
  if left==.nil | right==.nil then return rs~fail(.Error~NOTFOUND,"Cross join table not found")
  out=.array~new
  leftRows=left~readRows; rightRows=right~readRows
  do lrow over leftRows
    do rrow over rightRows
      out~append(self~qualifiedJoinRow(left,lrow,right,rrow))
    end
  end
  rs~rows=out; rs~affectedRows=out~items; rs~rowsScanned=leftRows~items+rightRows~items
  rs~accessPath="CTE_CROSS_SCAN"
  return rs

::method selectCrossJoinWithSidePredicate
  use arg leftName,rightName,side,predicate
  return self~selectCrossJoin(leftName,rightName)

::method genericJoin private
  use arg leftName,leftColumn,rightName,rightColumn
  rs=.DatabaseResult~new(.DatabaseOperationType~SELECT)
  left=self~table(leftName); right=self~table(rightName)
  if left==.nil then return rs~fail(.Error~NOTFOUND,"Table not found:" leftName)
  if right==.nil then return rs~fail(.Error~NOTFOUND,"Table not found:" rightName)
  lc=left~definition~canonicalColumn(leftColumn)
  rc=right~definition~canonicalColumn(rightColumn)
  if lc==.nil | rc==.nil then return rs~fail(.Error~SCHEMAERROR,"Unknown join column")
  leftRows=left~readRows; rightRows=right~readRows
  buckets=.table~new
  do rrow over rightRows
    v=rrow[rc]
    if v==.nil then iterate
    arr=buckets[v~string]
    if arr==.nil then arr=.array~new
    arr~append(rrow)
    buckets[v~string]=arr
  end
  out=.array~new
  do lrow over leftRows
    v=lrow[lc]
    if v==.nil then iterate
    matches=buckets[v~string]
    if matches==.nil then iterate
    do rrow over matches
      out~append(self~qualifiedJoinRow(left,lrow,right,rrow))
    end
  end
  rs~rows=out; rs~affectedRows=out~items; rs~rowsScanned=leftRows~items+rightRows~items
  rs~accessPath="CTE_JOIN_SCAN"
  return rs

::method qualifiedJoinRow private
  use arg left,lrow,right,rrow
  values=.table~new
  do col over left~definition~columns
    values[left~definition~name || "." || col~name]=lrow[col~name]
  end
  do col over right~definition~columns
    values[right~definition~name || "." || col~name]=rrow[col~name]
  end
  return .DatabaseRow~new(values)

::method currentIndexCandidateCount
  use arg tableName,column,wanted
  if self~cteTables[tableName~translate] \== .nil then return .nil
  return self~baseEngine~currentIndexCandidateCount(tableName,column,wanted)

::method joinMapSnapshot
  return self~baseEngine~joinMapSnapshot

::method queryPatternLog
  return self~baseEngine~queryPatternLog

::method tableMetadata
  use arg name
  t = self~cteTables[name~translate]
  if t == .nil then return self~baseEngine~tableMetadata(name)
  return t~definition

::method version
  return self~baseEngine~version
::method transaction
  return self~baseEngine~transaction
::method events
  return self~baseEngine~events
::method insert
  forward to (self~baseEngine)
::method insertMany
  forward to (self~baseEngine)
::method updateWhere
  forward to (self~baseEngine)
::method deleteWhere
  forward to (self~baseEngine)
::method createTable
  forward to (self~baseEngine)
::method dropTable
  forward to (self~baseEngine)
::method query
  forward to (self~baseEngine)
::method root
  return self~baseEngine~root
::method runtime
  return self~baseEngine~runtime

::class SQLPredicateParser public
::attribute tokens
::attribute position

::method parse
  use arg text
  self~tokens = self~tokenize(text)
  self~position = 1
  if self~tokens~items = 0 then raise syntax 93.900 additional("Empty WHERE predicate")
  tree = self~parseOr
  if self~position <= self~tokens~items then raise syntax 93.900 additional("Unexpected predicate token:" self~peek)
  return tree

::method parseOr private
  left = self~parseAnd
  do while self~peek~translate = "OR"
    self~take
    right = self~parseAnd
    left = .SQLLogicalPredicate~new("OR", left, right)
  end
  return left

::method parseAnd private
  left = self~parseNot
  do while self~peek~translate = "AND"
    self~take
    right = self~parseNot
    left = .SQLLogicalPredicate~new("AND", left, right)
  end
  return left

::method parseNot private
  if self~peek~translate = "NOT" then do
    self~take
    return .SQLNotPredicate~new(self~parseNot)
  end
  return self~parsePrimary

::method parsePrimary private
  if self~peek = "(" then do
    mark = self~position
    self~take
    node = self~tryGroup
    if node \== .nil then return node
    self~position = mark
    if self~valueGroupFails then do                      /* neither: say what the group of predicates says */
      self~position = mark
      self~take
      node = self~parseOr
      if self~take \= ")" then raise syntax 93.900 additional("Missing ')' in WHERE predicate")
      return node
    end
    self~position = mark
  end

  leftExpression = self~parseValueExpression
  next = self~take
  if next == .nil then raise syntax 93.900 additional("Expected predicate operator")
  upper = next~translate
  if upper = "IS" then do
    if \leftExpression~isA(.SQLColumnValueExpression) then raise syntax 93.900 additional("IS NULL requires a column reference")
    maybeNot = self~take
    if maybeNot == .nil then raise syntax 93.900 additional("IS requires NULL or NOT NULL")
    if maybeNot~translate = "NULL" then return .SQLNullPredicate~new(leftExpression~reference, .false)
    if maybeNot~translate = "NOT" then do
      nullWord = self~take
      if nullWord == .nil then raise syntax 93.900 additional("IS NOT requires NULL")
      if nullWord~translate \= "NULL" then raise syntax 93.900 additional("IS NOT requires NULL")
      return .SQLNullPredicate~new(leftExpression~reference, .true)
    end
    raise syntax 93.900 additional("IS requires NULL or NOT NULL")
  end

  if upper = "LIKE" then do
    rightExpression = self~parseValueExpression
    return .SQLLikePredicate~new(leftExpression, rightExpression)
  end

  if upper = "IN" then return self~parseInList(leftExpression, .false)

  if upper = "NOT" then do
    likeWord = self~take
    if likeWord == .nil then raise syntax 93.900 additional("NOT requires LIKE, IN or BETWEEN")
    if likeWord~translate = "IN" then return self~parseInList(leftExpression, .true)
    if likeWord~translate = "BETWEEN" then do
      lowExpression = self~parseValueExpression
      andWord = self~take
      if andWord == .nil then raise syntax 93.900 additional("BETWEEN requires AND")
      if andWord~translate \= "AND" then raise syntax 93.900 additional("BETWEEN requires AND")
      highExpression = self~parseValueExpression
      return .SQLNotPredicate~new(.SQLBetweenPredicate~new(leftExpression, lowExpression, highExpression))
    end
    if likeWord~translate \= "LIKE" then raise syntax 93.900 additional("Unsupported predicate operator: NOT " || likeWord)
    rightExpression = self~parseValueExpression
    return .SQLNotPredicate~new(.SQLLikePredicate~new(leftExpression, rightExpression))
  end

  if upper = "BETWEEN" then do
    lowExpression = self~parseValueExpression
    andWord = self~take
    if andWord == .nil then raise syntax 93.900 additional("BETWEEN requires AND")
    if andWord~translate \= "AND" then raise syntax 93.900 additional("BETWEEN requires AND")
    highExpression = self~parseValueExpression
    return .SQLBetweenPredicate~new(leftExpression, lowExpression, highExpression)
  end

  validOp = .false
  if next = "=" then validOp = .true
  if next = "<>" then validOp = .true
  if next = "!=" then validOp = .true
  if next = "<" then validOp = .true
  if next = "<=" then validOp = .true
  if next = ">" then validOp = .true
  if next = ">=" then validOp = .true
  if \validOp then raise syntax 93.900 additional("Unsupported predicate operator:" next)

  rightExpression = self~parseValueExpression
  if leftExpression~isA(.SQLColumnValueExpression) then do
    if rightExpression~isA(.SQLColumnValueExpression) then return .SQLColumnComparisonPredicate~new(leftExpression~reference, next, rightExpression~reference)
    if rightExpression~isA(.SQLLiteralValueExpression) then return .SQLComparisonPredicate~new(leftExpression~reference, next, rightExpression~value)
  end
  return .SQLExpressionComparisonPredicate~new(leftExpression, next, rightExpression)

::method valueGroupFails private
  signal on syntax
  ignore = self~parseValueExpression
  return wordPos(self~peek~translate, "= <> != < <= > >= IS LIKE IN NOT BETWEEN") = 0
syntax:
  return .true

::method parseInList private
  /* dev8: '(' item [, item ...] ')' after IN / NOT IN.  A SELECT here
     means the caller did not expand the subquery first; refuse by name
     rather than guess.  An empty list is a syntax error, as in Db2. */
  use arg leftExpression, negate
  if self~take \= "(" then raise syntax 93.900 additional("IN requires '('")
  if self~peek~translate = "SELECT" then raise syntax 93.900 additional("IN subquery is not implemented in this predicate context")
  if self~peek = ")" then raise syntax 93.900 additional("IN list must not be empty")
  items = .array~new
  do forever
    items~append(self~parseValueExpression)
    next = self~take
    if next = "," then iterate
    if next = ")" then leave
    raise syntax 93.900 additional("IN list requires ',' or ')'")
  end
  return .SQLInPredicate~new(leftExpression, items, negate)

::method parseValueExpression private
  /* dev19: + and - beside ||, and * and / below them, as in SQL */
  left = self~parseValueTerm
  do forever
    op = self~peek
    if op == "||" then do
      self~take
      left = .SQLConcatValueExpression~new(left, self~parseValueTerm)
    end
    else if op == "+" | op == "-" then do
      self~take
      left = .SQLArithmeticValueExpression~new(left, op, self~parseValueTerm)
    end
    else leave
  end
  return left

::method parseValueTerm private
  left = self~parseValueFactor
  do forever
    op = self~peek
    if op \== "*" & op \== "/" then leave
    self~take
    left = .SQLArithmeticValueExpression~new(left, op, self~parseValueFactor)
  end
  return left

::method parseValueFactor private
  if self~peek == "(" then do
    self~take
    inner = self~parseValueExpression
    if self~take \== ")" then raise syntax 93.900 additional("Missing ')' in an expression")
    return inner
  end
  if self~peek == "-" then do
    self~take
    return .SQLArithmeticValueExpression~new(.SQLLiteralValueExpression~new(0), "-", self~parseValueFactor)
  end
  if self~peek == "+" then do
    self~take
    return self~parseValueFactor
  end
  return self~parseValueAtom

/* dev19: ( at the start of a comparison may open a group of predicates, (A = 1 OR B = 2), or a value, (A + 1) * 2 > 5.
   The group is tried first; when what is inside is no predicate, it is read as a value. */
::method tryGroup private
  signal on syntax
  node = self~parseOr
  if self~take \== ")" then return .nil
  after = self~peek
  if wordPos(after, "= <> != < <= > >= + - * / ||") > 0 then return .nil
  return node
syntax:
  return .nil

::method parseValueAtom private
  token = self~take
  if token == .nil then raise syntax 93.900 additional("Expected value expression")
  upper = token~translate
  if self~peek = "(" then do
    if upper = "CAST" then do
      self~take
      child = self~parseValueExpression
      asToken = self~take
      if asToken == .nil then raise syntax 93.900 additional("CAST requires AS")
      if asToken~translate \= "AS" then raise syntax 93.900 additional("CAST requires AS")
      target = self~take
      if target == .nil then raise syntax 93.900 additional("CAST requires target type")
      if target~translate \= "VARCHAR" then raise syntax 93.900 additional("Unsupported CAST target:" target)
      if self~take \= ")" then raise syntax 93.900 additional("Missing ')' in CAST")
      return .SQLCastValueExpression~new(child, target)
    end
    if upper \= "UPPER" & upper \= "LOWER" & upper \= "SUBSTR" & upper \= "CHAR_LENGTH" & upper \= "CHARACTER_LENGTH" & upper \= "OCTET_LENGTH" & ,
       wordpos(upper, "TRIM LTRIM RTRIM CONCAT LEFT RIGHT LENGTH") = 0 & ,
       upper \= "ST_SRID" & upper \= "ST_GEOMETRYTYPE" & upper \= "ST_X" & upper \= "ST_Y" & ,
       upper \= "ST_WITHIN" & upper \= "ST_INTERSECTS" then ,
      if \.SQLFunctionRegistry~has(upper) then raise syntax 93.900 additional("Unsupported SQL function:" token)
    self~take
    args = .array~new
    if self~peek \= ")" then do
      do forever
        args~append(self~parseValueExpression)
        if self~peek = "," then do
          self~take
          iterate
        end
        leave
      end
    end
    if self~take \= ")" then raise syntax 93.900 additional("Missing ')' in SQL function")
    return .SQLFunctionValueExpression~new(upper, args)
  end
  if token~translate = "NULL" then return .SQLLiteralValueExpression~new(.nil)
  if token~translate = "TRUE" then return .SQLLiteralValueExpression~new("TRUE")
  if token~translate = "FALSE" then return .SQLLiteralValueExpression~new("FALSE")
  if token~length >= 2 then do
    first = token~left(1)
    last = token~right(1)
    if first = "'" & last = "'" then return .SQLLiteralValueExpression~new(self~literalValue(token))
    if first = '"' & last = '"' then return .SQLLiteralValueExpression~new(self~literalValue(token))
  end
  if datatype(token, "N") then return .SQLLiteralValueExpression~new(token)
  return .SQLColumnValueExpression~new(token)

::method looksLikeColumnReference private
  use arg token
  text = token~strip
  if text~pos(".") = 0 then return .false
  if datatype(text, "N") then return .false
  first = text~left(1)
  if first = "'" then return .false
  if first = '"' then return .false
  return .true

::method peek private
  if self~position > self~tokens~items then return ""
  return self~tokens[self~position]

::method take private
  if self~position > self~tokens~items then return .nil
  value = self~tokens[self~position]
  self~position += 1
  return value

::method literalValue private
  use arg token
  if token~translate = "NULL" then return .nil
  if token~length >= 2 then do
    first = token~left(1)
    last = token~right(1)
    quoted = .false
    if first = "'" then do
      if last = "'" then quoted = .true
    end
    if first = '"' then do
      if last = '"' then quoted = .true
    end
    if quoted then do
      inner = token~substr(2, token~length - 2)
      return inner~changeStr(first || first, first)
    end
  end
  return token

::method tokenize private
  use arg text
  out = .array~new
  current = ""
  quote = ""
  i = 1
  do while i <= text~length
    ch = text~substr(i, 1)
    if quote \= "" then do
      current ||= ch
      if ch = quote then do
        doubled = .false
        if i < text~length then do
          if text~substr(i + 1, 1) = quote then doubled = .true
        end
        if doubled then do
          current ||= quote
          i += 1
        end
        else quote = ""
      end
    end
    else if ch = "'" then do
      if current \= "" then do
        out~append(current)
        current = ""
      end
      quote = ch
      current = ch
    end
    else if ch = '"' then do
      if current \= "" then do
        out~append(current)
        current = ""
      end
      quote = ch
      current = ch
    end
    else if ch = " " then do
      if current \= "" then do
        out~append(current)
        current = ""
      end
    end
    else if ch = "09"x then do
      if current \= "" then do
        out~append(current)
        current = ""
      end
    end
    else if ch = "(" then do
      if current \= "" then do
        out~append(current)
        current = ""
      end
      out~append(ch)
    end
    else if ch = "," then do
      if current \= "" then do
        out~append(current)
        current = ""
      end
      out~append(ch)
    end
    else if ch = ")" then do
      if current \= "" then do
        out~append(current)
        current = ""
      end
      out~append(ch)
    end
    else if ch = "<" then do
      if current \= "" then do
        out~append(current)
        current = ""
      end
      op = ch
      if i < text~length then do
        n = text~substr(i + 1, 1)
        if n = "=" then do
          op ||= n
          i += 1
        end
        else if n = ">" then do
          op ||= n
          i += 1
        end
      end
      out~append(op)
    end
    else if ch = ">" then do
      if current \= "" then do
        out~append(current)
        current = ""
      end
      op = ch
      if i < text~length then do
        if text~substr(i + 1, 1) = "=" then do
          op ||= "="
          i += 1
        end
      end
      out~append(op)
    end
    else if ch = "|" then do
      if current \= "" then do
        out~append(current)
        current = ""
      end
      if i < text~length then do
        if text~substr(i + 1, 1) = "|" then do
          out~append("||")
          i += 1
        end
        else raise syntax 93.900 additional("Unexpected predicate token: |")
      end
      else raise syntax 93.900 additional("Unexpected predicate token: |")
    end
    else if ch = "!" then do
      if current \= "" then do
        out~append(current)
        current = ""
      end
      if i < text~length then do
        if text~substr(i + 1, 1) = "=" then do
          out~append("!=")
          i += 1
        end
        else out~append(ch)
      end
      else out~append(ch)
    end
    else if ch = "=" then do
      if current \= "" then do
        out~append(current)
        current = ""
      end
      out~append(ch)
    end
    else if ch == "+" & current == "" & \self~endsValue(out) & i < text~length & pos(text~substr(min(i + 1, text~length), 1), "0123456789.") > 0 then current = ch      /* dev19: +7 is a number */
    else if ch == "+" & current \== "" & (current~right(1) == "E" | current~right(1) == "e") & datatype(current~left(max(1, current~length - 1)), "N") then current ||= ch      /* 1E+3 */
    else if ch == "+" | ch == "/" | (ch == "*" & (current \== "" | (out~items > 0 & self~endsValue(out)))) then do      /* dev19 */
      if current \= "" then do
        out~append(current)
        current = ""
      end
      out~append(ch)
    end
    else if ch == "-" then do                            /* dev19: a sign of a number, or the operator */
      if current \== "" then do
        e = current~right(1)
        if (e == "E" | e == "e") & datatype(current~left(current~length - 1), "N") then current ||= ch      /* 1E-3 */
        else do
          out~append(current)
          current = ""
          out~append(ch)
        end
      end
      else if out~items > 0 & self~endsValue(out) then out~append(ch)
      else if pos(text~substr(min(i + 1, text~length), 1), "0123456789.") > 0 & i < text~length then current = ch      /* the sign of a number */
      else out~append(ch)                                /* a minus before a name or a parenthesis */
    end
    else current ||= ch
    i += 1
  end
  if quote \= "" then raise syntax 93.900 additional("Unterminated quoted literal")
  if current \= "" then out~append(current)
  return out

/* Does the last token end a value (a name, a number, a text, a closing parenthesis)?  Then - and * after it are operators. */
::method endsValue private
  use arg out
  if out~items = 0 then return .false
  last = out[out~items]
  if last == ")" then return .true
  if wordPos(last, "( , = <> != < <= > >= + - * / ||") > 0 then return .false
  if wordPos(last~translate, "AND OR NOT IN LIKE BETWEEN IS") > 0 then return .false
  return .true

::class DelimitedTableStorage public
::attribute tablePath
::attribute definition
::attribute dataPath

::method init
  use arg tablePath, definition
  self~tablePath = tablePath
  self~definition = definition
  self~dataPath = tablePath || "/data"

::method newCsv
  use arg path = .nil, headers = .true
  if path == .nil then path = self~dataPath
  csv = .CsvStream~new(path, headers)
  csv~delimiter = self~definition~delimiterDefinition~resolved
  csv~qualifier = self~definition~qualifier
  return csv

::method isTombstoneFields private
  use arg fields
  if fields == .nil then return .false
  if fields~items \= 1 then return .false
  value = fields[1]
  if value == .nil then return .false
  value = value~string
  if value~length = 0 then return .false
  if value~verify(self~definition~tombstoneByte, "N") = 0 then return .true
  return .false

::method fieldsToRow private
  use arg fields
  vals = .table~new
  rawVals = .table~new
  typeNames = .table~new
  i = 1
  do col over self~definition~columns
    value = fields[i]
    if value == .nil then value = ""
    rawVals[col~name] = value
    typeNames[col~name] = col~type
    if value == self~definition~nullToken then do
      vals[col~name] = .nil
      rawVals[col~name] = .nil
    end
    else do
      if self~definition~escapes then if value~pos(x2c("1B")) > 0 then do
        value = self~unstored(value)
        rawVals[col~name] = value
      end
      vals[col~name] = col~coerce(value)
    end
    i += 1
  end
  return .DatabaseRow~new(vals, rawVals, typeNames)

::method readLocatedRows
  entries = .array~new
  if stream(self~dataPath, "c", "query exists") = "" then return entries

  csv = self~newCsv(self~dataPath, self~definition~header)
  csv~open("READ")
  state = csv~state
  if state \= "READY:" then do
    if state \= "READY" then raise syntax 93.900 additional("Unable to open table data:" self~dataPath)
  end

  nextPhysicalLine = 1
  if self~definition~header then nextPhysicalLine = 2

  do while csv~chars > 0
    startLine = nextPhysicalLine
    fields = csv~csvLineIn
    rawText = csv~rawText
    consumedLines = rawText~countStr(csv~lineEnd) + 1
    nextPhysicalLine += consumedLines

    if fields~items = 0 then iterate
    if self~isTombstoneFields(fields) then iterate

    entry = .table~new
    entry["row"] = self~fieldsToRow(fields)
    entry["line"] = startLine
    entry["lineCount"] = consumedLines
    entries~append(entry)
  end
  csv~close
  return entries

::method readRows
  rowsOut = .array~new
  do entry over self~readLocatedRows
    rowsOut~append(entry["row"])
  end
  return rowsOut

/* dev18 (REQ-00016815, faults 2 and 3): a table made from this version on (escapes: true in table.yaml) keeps
   - a carriage return, which the reading by lines took away, as ESC r;
   - the text that is spelled like the null token (\N), which came back as NULL, as ESC 0 and the text;
   - an escape character itself as ESC ESC.
   A table made before has no such key, and is written and read as before. */
::method stored private
  use arg value
  text = value~string; q = self~definition~qualifier      /* dev23: the CSV writer takes '"q"' for a text that is quoted already, loses its marks and breaks the line */
  asQuoted = text~length > 1 & text~left(1) == q & text~right(1) == q
  if \self~definition~escapes then do; if asQuoted then raise syntax 93.900 additional("A text that begins and ends with" q "cannot be kept in a table made before v0.94-dev18: make the table again"); return value; end
  if asQuoted then return x2c("1B") || "0" || self~escapedText(text)
  esc = x2c("1B"); cr = x2c("0D")
  if text == self~definition~nullToken then return esc || "0" || text
  if datatype(text, "N") then if text \== text~strip then return esc || "0" || self~escapedText(text)      /* dev23: the CSV writer takes '1   ' for a number and drops the blanks: a CHAR(4) came back as '1' */
  if text~pos(esc) = 0 & text~pos(cr) = 0 & text~pos(self~definition~tombstoneByte) = 0 then return value
  return self~escapedText(text)
::method escapedText private
  use strict arg text
  return text~changeStr(x2c("1B"), x2c("1B1B"))~changeStr(x2c("0D"), x2c("1B") || "r")~changeStr(self~definition~tombstoneByte, x2c("1B") || "d")

::method unstored private
  use arg text
  esc = x2c("1B")
  if text~left(2) == esc || "0" then do; text = text~substr(3); if text == self~definition~nullToken then return text; if text~pos(esc) = 0 then return text; end      /* dev23: behind the mark the text may have escapes of its own */
  out = .MutableBuffer~new
  i = 1
  do forever
    p = text~pos(esc, i)
    if p = 0 then do; out~append(text~substr(i)); leave; end
    out~append(text~substr(i, p - i))
    next = text~substr(p + 1, 1)
    if next == "r" then out~append(x2c("0D"))
    else if next == "d" then out~append(self~definition~tombstoneByte)      /* dev23: the byte that marks a removed row; a text with it was refused */
    else if next == esc then out~append(esc)
    else out~append(esc || next)             /* not ours: kept as it is */
    i = p + 2
  end
  return out~string

::method validateWritableValue private
  use arg value
  if value == .nil then return .true
  if self~definition~escapes then return .true      /* dev23 */
  text = value~string
  if text~pos(self~definition~tombstoneByte) > 0 then raise syntax 93.900 additional("Value contains reserved table tombstone byte x" || self~definition~tombstoneHex)
  return .true

::method writeRows
  use arg rows
  tmp = self~dataPath || ".new"
  csv = self~newCsv(tmp, .true)
  csv~open("WRITE REPLACE")
  headers = csv~getHeaders
  i = 1
  do name over self~definition~columnNames
    headers~field(i)~name = name
    i += 1
  end
  csv~setHeaders(headers)
  do row over rows
    values = .array~new
    i = 1
    do name over self~definition~columnNames
      v = row[name]
      if v == .nil then v = self~definition~nullToken
      ignore = self~validateWritableValue(v)
      if .NoSQLUnicodeSupport~isUnicodeValue(v) then values[i] = .NoSQLUnicodeSupport~raw(v)
      else values[i] = v
      if row[name] \== .nil then values[i] = self~stored(values[i])
      i += 1
    end
    csv~csvLineOut(values)
  end
  csv~close
  call SysFileDelete self~dataPath || ".old"
  if stream(self~dataPath, "c", "query exists") \= "" then do
    moveRc = SysFileMove(self~dataPath, self~dataPath || ".old")
    if moveRc \= 0 then raise syntax 93.900 additional("Unable to retire old table data")
  end
  moveRc = SysFileMove(tmp, self~dataPath)
  if moveRc \= 0 then raise syntax 93.900 additional("Unable to install new table data")
  call SysFileDelete self~dataPath || ".old"
  return rows~items

::method appendRow
  use arg row
  csv = self~newCsv(self~dataPath, self~definition~header)
  csv~open("WRITE APPEND")
  values = .array~new
  i = 1
  do name over self~definition~columnNames
    v = row[name]
    if v == .nil then v = self~definition~nullToken
    ignore = self~validateWritableValue(v)
    if .NoSQLUnicodeSupport~isUnicodeValue(v) then values[i] = .NoSQLUnicodeSupport~raw(v)
    else values[i] = v
    if row[name] \== .nil then values[i] = self~stored(values[i])
    i += 1
  end
  csv~csvLineOut(values)
  csv~close
  return 1

::method preferTombstoneMutation
  size = stream(self~dataPath, "c", "query size")
  if size == "" then size = 0
  return size >= self~definition~tombstoneThresholdBytes

::method physicalLineCount
  if stream(self~dataPath, "c", "query exists") = "" then return 0
  s = .stream~new(self~dataPath)
  s~open("READ")
  count = 0
  do while s~lines > 0
    ignore = s~linein
    count += 1
  end
  s~close
  return count

::method rawPhysicalLine
  use arg lineNumber
  s = .stream~new(self~dataPath)
  s~open("READ")
  line = s~linein(lineNumber)
  s~close
  return line

::method isPhysicalLineTombstone
  use arg lineNumber
  line = self~rawPhysicalLine(lineNumber)
  if line~length = 0 then return .false
  if line~verify(self~definition~tombstoneByte, "N") = 0 then return .true
  return .false

::method physicalLineStartByte private
  use arg lineNumber
  if lineNumber < 1 then raise syntax 93.900 additional("Physical line number must be positive")
  s = .stream~new(self~dataPath)
  s~open("READ")
  data = s~charin(, s~chars)
  s~close
  pos = 1
  if lineNumber = 1 then return pos
  do n = 1 to lineNumber - 1
    nl = data~pos(x2c("0A"), pos)
    if nl = 0 then raise syntax 93.900 additional("Physical line does not exist:" lineNumber)
    pos = nl + 1
  end
  return pos

::method tombstonePhysicalLine
  use arg lineNumber
  oldLine = self~rawPhysicalLine(lineNumber)
  if oldLine~length = 0 then raise syntax 93.900 additional("Cannot tombstone empty/nonexistent physical line:" lineNumber)
  filler = self~definition~tombstoneByte~copies(oldLine~length)
  bytePos = self~physicalLineStartByte(lineNumber)
  s = .stream~new(self~dataPath)
  s~open("WRITE")
  rc = s~charout(filler, bytePos)
  s~close
  if rc \= 0 then raise syntax 93.900 additional("Unable to tombstone physical line:" lineNumber)
  return oldLine~length

::method compact
  rows = self~readRows
  self~writeRows(rows)
  return rows~items

::class FileDatabaseTable public
::attribute path
::attribute definition
::attribute storage
::attribute engine

::method init
  use arg path, engine = .nil
  self~path = path
  self~engine = engine
  self~definition = .TableDefinition~new(path || "/table.yaml")
  self~storage = .DelimitedTableStorage~new(path, self~definition)
  self~recoverPendingPhysicalMutation

::method pendingMutationPath private
  return self~path || "/pending-mutation.yaml"

::method beginPendingPhysicalMutation private
  use arg operation, oldLine, expectedNewLine, changes, rowCount
  raw = .table~new
  raw["operation"] = operation
  raw["timestamp"] = .DateTime~new~utcIsoDate
  raw["oldLine"] = oldLine
  raw["expectedNewLine"] = expectedNewLine
  raw["changes"] = changes
  raw["rowCount"] = rowCount
  raw["targetGeneration"] = self~definition~generation + 1
  raw["phase"] = "PREPARED"
  .Yaml~toYamlFile(raw, self~pendingMutationPath)
  return raw["targetGeneration"]

::method setPendingPhysicalPhase private
  use arg phase
  p = self~pendingMutationPath
  if stream(p, "c", "query exists") = "" then return .false
  raw = .Yaml~new~parseFile(p)
  raw["phase"] = phase
  .Yaml~toYamlFile(raw, p)
  return .true

::method clearPendingPhysicalMutation private
  call SysFileDelete self~pendingMutationPath
  return .true

::method ensureMutationJournal private
  use arg generation, operation, changes, timestamp = .nil
  journalPath = self~path || "/journal"
  call SysMkDir journalPath
  fileName = generation~format(10,0)~strip~changestr(" ", "0") || ".yaml"
  journalFile = journalPath || "/" || fileName
  if stream(journalFile, "c", "query exists") \= "" then return .true
  event = .table~new
  event["generation"] = generation
  event["operation"] = operation
  if timestamp == .nil then timestamp = .DateTime~new~utcIsoDate
  event["timestamp"] = timestamp
  if changes \== .nil then event["changes"] = changes
  .Yaml~toYamlFile(event, journalFile)
  return .true

::method recordMutationAtGeneration private
  use arg operation, changes, rowCount, targetGeneration, timestamp = .nil
  raw = .Yaml~new~parseFile(self~path || "/table.yaml")
  current = raw["generation"]
  if current == .nil then current = 0
  if current < targetGeneration then do
    raw["generation"] = targetGeneration
    if rowCount \== .nil then raw["rowCount"] = rowCount
    .Yaml~toYamlFile(raw, self~path || "/table.yaml")
    self~definition~generation = targetGeneration
    if rowCount \== .nil then self~definition~rowCount = rowCount
  end
  ignore = self~ensureMutationJournal(targetGeneration, operation, changes, timestamp)
  return targetGeneration

::method recoverPendingPhysicalMutation private
  p = self~pendingMutationPath
  if stream(p, "c", "query exists") = "" then return .true

  raw = .Yaml~new~parseFile(p)
  operation = raw["operation"]
  mutationTimestamp = raw["timestamp"]
  oldLine = raw["oldLine"]
  expectedNewLine = raw["expectedNewLine"]
  changes = raw["changes"]
  rowCount = raw["rowCount"]
  targetGeneration = raw["targetGeneration"]

  if self~definition~generation >= targetGeneration then do
    ignore = self~ensureMutationJournal(targetGeneration, operation, changes, mutationTimestamp)
    self~clearPendingPhysicalMutation
    return .true
  end

  if operation = "UPDATE" then do
    newExists = self~storage~physicalLineCount >= expectedNewLine
    if newExists then do
      if \self~storage~isPhysicalLineTombstone(oldLine) then ignore = self~storage~tombstonePhysicalLine(oldLine)
      ignore = self~recordMutationAtGeneration(operation, changes, rowCount, targetGeneration, mutationTimestamp)
    end
    -- If the append never happened, authoritative old row is intact: abort intent.
    self~clearPendingPhysicalMutation
    return .true
  end

  if operation = "DELETE" then do
    if self~storage~isPhysicalLineTombstone(oldLine) then ,
      ignore = self~recordMutationAtGeneration(operation, changes, rowCount, targetGeneration, mutationTimestamp)
    self~clearPendingPhysicalMutation
    return .true
  end

  self~clearPendingPhysicalMutation
  return .true

::method readRows
  return self~storage~readRows

::method rowCount
  count = self~definition~rowCount
  if count == .nil then return self~readRows~items
  return count

::method selectAll
  return self~storage~readRows

::method selectWhere
  use arg predicate
  found = .array~new
  do row over self~storage~readRows
    if predicate == .nil then found~append(row)
    else do
      if predicate~evaluate(row, self~definition) == .true then found~append(row)
    end
  end
  return found

::method emitMutationEvent private
  use arg type, operation, changes, canVeto = .false
  if self~engine == .nil then return .nil
  event = .DatabaseEvent~new(type, self~definition~name, operation, changes, self~engine, canVeto)
  if canVeto then do
    self~engine~events~dispatch(event)
    if event~vetoed then raise syntax 93.900 additional(event~vetoMessage)
    return event
  end
  signal on syntax name afterEventError
  self~engine~events~dispatch(event)
  signal off syntax
  return event
afterEventError:
  signal off syntax
  return event

::method primaryKeyFastCache private
  if self~engine == .nil then return .nil
  if self~definition~primaryKey~items \= 1 then return .nil
  if self~definition~uniqueConstraints~items > 0 then return .nil
  cache = self~engine~primaryKeyCache(self~definition~name)
  if \cache~usable then return .nil
  return cache

::method primaryKeyEntryForPredicate private
  use arg predicate
  cache = self~primaryKeyFastCache
  if cache == .nil then return .nil
  if \predicate~isA(.SQLComparisonPredicate) then return .nil
  if predicate~operator \= "=" then return .nil
  pkName = self~definition~primaryKey[1]
  canonical = self~definition~canonicalColumn(predicate~column)
  if canonical == .nil then return .nil
  if \canonical~caselessEquals(pkName) then return .nil
  col = self~definition~column(pkName)
  wanted = col~coerce(predicate~value)
  probe = .DatabaseRow~new
  probe[pkName] = wanted
  sig = self~primaryKeySignature(probe)
  out = .table~new
  out["cache"] = cache
  out["signature"] = sig
  out["entry"] = cache~lookup(sig)
  return out

::method validateFastPrimaryKeyCandidate private
  use arg candidate, cache, ignoreSignature = .nil
  do col over self~definition~columns
    if candidate[col~name] == .nil then do
      if \col~nullable then raise syntax 93.900 additional("NOT NULL constraint failed:" col~name)
    end
  end
  pkName = self~definition~primaryKey[1]
  if candidate[pkName] == .nil then raise syntax 93.900 additional("PRIMARY KEY may not contain NULL:" pkName)
  sig = self~primaryKeySignature(candidate)
  existing = cache~lookup(sig)
  if existing \== .nil then do
    if ignoreSignature == .nil then raise syntax 93.900 additional("PRIMARY KEY constraint failed")
    if sig \= ignoreSignature then raise syntax 93.900 additional("PRIMARY KEY constraint failed")
  end
  return sig

::method rowPhysicalLineCount private
  use arg row
  count = 1
  do name over self~definition~columnNames
    v = row[name]
    if v == .nil then iterate
    count += v~string~countStr(x2c("0A"))
  end
  return count

::method insert
  use arg values
  if values~isA(.DatabaseRow) then inputRow = values
  else inputRow = .DatabaseRow~new(values)
  row = self~definition~coerceRow(inputRow)

  cache = self~primaryKeyFastCache
  if cache \== .nil then do
    sig = self~validateFastPrimaryKeyCandidate(row, cache)
    changes = .array~new
    change = .table~new
    change["after"] = row~values~copy
    changes~append(change)
    ignore = self~emitMutationEvent(.DatabaseEventType~BEFORE_INSERT, "INSERT", changes, .true)

    physicalLine = cache~lastPhysicalLine + 1
    lineCount = self~rowPhysicalLineCount(row)
    change["newPhysicalLine"] = physicalLine
    self~storage~appendRow(row)
    rowCount = self~definition~rowCount
    if rowCount == .nil then rowCount = cache~entries~items
    rowCount += 1
    generation = self~recordMutation("INSERT", changes, rowCount)
    ignore = cache~add(sig, row, physicalLine, lineCount, generation)
    ignore = self~emitMutationEvent(.DatabaseEventType~AFTER_INSERT, "INSERT", changes, .false)
    return 1
  end

  rows = self~storage~readRows
  self~validateConstraints(row, rows, .nil)
  rows~append(row)
  changes = .array~new
  change = .table~new
  change["after"] = row~values~copy
  changes~append(change)
  ignore = self~emitMutationEvent(.DatabaseEventType~BEFORE_INSERT, "INSERT", changes, .true)
  self~storage~appendRow(row)
  generation = self~recordMutation("INSERT", changes, rows~items)
  if self~engine \== .nil then ignore = self~engine~invalidatePrimaryKeyCache(self~definition~name)
  ignore = self~emitMutationEvent(.DatabaseEventType~AFTER_INSERT, "INSERT", changes, .false)
  return 1

::method insertMany
  use arg valuesRows
  rows = self~storage~readRows
  candidateRows = .array~new
  do existingRow over rows
    candidateRows~append(existingRow)
  end
  insertedRows = .array~new
  do values over valuesRows
    if values~isA(.DatabaseRow) then inputRow = values
    else inputRow = .DatabaseRow~new(values)
    row = self~definition~coerceRow(inputRow)
    candidateRows~append(row)
    insertedRows~append(row)
  end
  /* dev9: was validateConstraints(candidate, allRows) per row --
     O(rows^2) pairwise compare, the quadratic in long INSERTs.
     Hash each PK/unique key once instead; same errors. */
  self~validateBatchConstraints(rows, insertedRows)
  if insertedRows~items > 0 then do
    changes = .array~new
    do row over insertedRows
      change = .table~new
      change["after"] = row~values~copy
      changes~append(change)
    end
    ignore = self~emitMutationEvent(.DatabaseEventType~BEFORE_INSERT, "INSERT", changes, .true)
    self~storage~writeRows(candidateRows)
    self~recordMutation("INSERT", changes, candidateRows~items)
    if self~engine \== .nil then ignore = self~engine~invalidatePrimaryKeyCache(self~definition~name)
    ignore = self~emitMutationEvent(.DatabaseEventType~AFTER_INSERT, "INSERT", changes, .false)
  end
  return insertedRows~items

::method updateWhere
  use arg predicate, assignments, computer = .nil      /* dev15: computer~valuesFor(row) gives the values of that row, or .nil to leave it */
  normalized = .table~new
  do key over assignments
    c = self~definition~canonicalColumn(key)
    if c == .nil then raise syntax 93.900 additional("Unknown column:" key)
    col = self~definition~column(c)
    normalized[c] = col~coerce(assignments[key])
  end

  fast = .nil
  if computer == .nil then fast = self~primaryKeyEntryForPredicate(predicate)
  if fast \== .nil then do
    entry = fast["entry"]
    if entry == .nil then return 0
    if entry["lineCount"] = 1 then do
      if self~storage~preferTombstoneMutation then do
        row = entry["row"]
        candidate = row~copy
        do key over normalized
          candidate[key] = normalized[key]
        end
        candidate = self~definition~coerceRow(candidate)
        newSig = self~validateFastPrimaryKeyCandidate(candidate, fast["cache"], fast["signature"])

        changes = .array~new
        change = .table~new
        change["before"] = row~values~copy
        change["after"] = candidate~values~copy
        change["oldPhysicalLine"] = entry["line"]
        changes~append(change)
        ignore = self~emitMutationEvent(.DatabaseEventType~BEFORE_UPDATE, "UPDATE", changes, .true)

        expectedNewLine = fast["cache"]~lastPhysicalLine + 1
        change["newPhysicalLine"] = expectedNewLine
        targetGeneration = self~beginPendingPhysicalMutation("UPDATE", entry["line"], expectedNewLine, changes, self~definition~rowCount)
        self~storage~appendRow(candidate)
        ignore = self~setPendingPhysicalPhase("APPENDED")
        ignore = self~storage~tombstonePhysicalLine(entry["line"])
        ignore = self~setPendingPhysicalPhase("TOMBSTONED")
        generation = self~recordMutationAtGeneration("UPDATE", changes, self~definition~rowCount, targetGeneration)
        self~clearPendingPhysicalMutation
        ignore = fast["cache"]~replace(fast["signature"], newSig, candidate, expectedNewLine, self~rowPhysicalLineCount(candidate), generation)
        ignore = self~emitMutationEvent(.DatabaseEventType~AFTER_UPDATE, "UPDATE", changes, .false)
        return 1
      end
    end
  end

  located = self~storage~readLocatedRows
  rows = .array~new
  do entry over located
    rows~append(entry["row"])
  end

  newRows = .array~new
  changes = .array~new
  changedCandidates = .array~new
  changedRowNumbers = .array~new
  affected = 0
  matchedEntry = .nil
  matchedCandidate = .nil
  rowNumber = 0

  do entry over located
    row = entry["row"]
    rowNumber += 1
    matched = .true
    if predicate \== .nil then matched = (predicate~evaluate(row, self~definition) == .true)
    own = .nil
    if matched then if computer \== .nil then do
      own = computer~valuesFor(row)
      if own == .nil then matched = .false
    end
    if matched then do
      candidate = row~copy
      do key over normalized
        candidate[key] = normalized[key]
      end
      if own \== .nil then do key over own
        c = self~definition~canonicalColumn(key)
        if c == .nil then raise syntax 93.900 additional("Unknown column:" key)
        candidate[c] = self~definition~column(c)~coerce(own[key])
      end
      candidate = self~definition~coerceRow(candidate)
      newRows~append(candidate)
      changedCandidates~append(candidate)
      changedRowNumbers~append(rowNumber)

      change = .table~new
      change["before"] = row~values~copy
      change["after"] = candidate~values~copy
      change["oldPhysicalLine"] = entry["line"]
      changes~append(change)

      affected += 1
      matchedEntry = entry
      matchedCandidate = candidate
    end
    else newRows~append(row)
  end

  if affected > 0 then do
    self~validateChangedConstraints(newRows, changedCandidates)

    ignore = self~emitMutationEvent(.DatabaseEventType~BEFORE_UPDATE, "UPDATE", changes, .true)

    -- Fast path: one single-physical-line row. Append replacement first, then
    -- tombstone old line. The pending intent makes an interrupted append-first
    -- update recoverable without ever preferring data loss.
    useFastPhysical = .false
    if affected = 1 then do
      if matchedEntry \== .nil then do
        if matchedEntry["lineCount"] = 1 then do
          if self~storage~preferTombstoneMutation then useFastPhysical = .true
        end
      end
    end
    if useFastPhysical then do
      expectedNewLine = self~storage~physicalLineCount + 1
      changes[1]["newPhysicalLine"] = expectedNewLine
      targetGeneration = self~beginPendingPhysicalMutation("UPDATE", matchedEntry["line"], expectedNewLine, changes, rows~items)
      self~storage~appendRow(matchedCandidate)
      ignore = self~setPendingPhysicalPhase("APPENDED")
      ignore = self~storage~tombstonePhysicalLine(matchedEntry["line"])
      ignore = self~setPendingPhysicalPhase("TOMBSTONED")
      ignore = self~recordMutationAtGeneration("UPDATE", changes, rows~items, targetGeneration)
      self~clearPendingPhysicalMutation
    end
    else do
      self~storage~writeRows(newRows)
      self~recordMutation("UPDATE", changes, newRows~items)
      if self~engine \== .nil then ignore = self~engine~invalidatePrimaryKeyCache(self~definition~name)
    end

    ignore = self~emitMutationEvent(.DatabaseEventType~AFTER_UPDATE, "UPDATE", changes, .false)
  end
  return affected

::method deleteWhere
  use arg predicate

  fast = self~primaryKeyEntryForPredicate(predicate)
  if fast \== .nil then do
    entry = fast["entry"]
    if entry == .nil then return 0
    if entry["lineCount"] = 1 then do
      if self~storage~preferTombstoneMutation then do
        row = entry["row"]
        changes = .array~new
        change = .table~new
        change["before"] = row~values~copy
        change["oldPhysicalLine"] = entry["line"]
        changes~append(change)
        ignore = self~emitMutationEvent(.DatabaseEventType~BEFORE_DELETE, "DELETE", changes, .true)

        newRowCount = self~definition~rowCount
        if newRowCount == .nil then newRowCount = fast["cache"]~entries~items
        newRowCount -= 1
        targetGeneration = self~beginPendingPhysicalMutation("DELETE", entry["line"], .nil, changes, newRowCount)
        ignore = self~storage~tombstonePhysicalLine(entry["line"])
        ignore = self~setPendingPhysicalPhase("TOMBSTONED")
        generation = self~recordMutationAtGeneration("DELETE", changes, newRowCount, targetGeneration)
        self~clearPendingPhysicalMutation
        ignore = fast["cache"]~remove(fast["signature"], generation)
        ignore = self~emitMutationEvent(.DatabaseEventType~AFTER_DELETE, "DELETE", changes, .false)
        return 1
      end
    end
  end

  located = self~storage~readLocatedRows
  rows = .array~new
  kept = .array~new
  changes = .array~new
  affected = 0
  matchedEntry = .nil

  do entry over located
    row = entry["row"]
    rows~append(row)
    matched = .true
    if predicate \== .nil then matched = (predicate~evaluate(row, self~definition) == .true)
    if matched then do
      affected += 1
      matchedEntry = entry
      change = .table~new
      change["before"] = row~values~copy
      change["oldPhysicalLine"] = entry["line"]
      changes~append(change)
    end
    else kept~append(row)
  end

  if affected > 0 then do
    ignore = self~emitMutationEvent(.DatabaseEventType~BEFORE_DELETE, "DELETE", changes, .true)

    useFastPhysical = .false
    if affected = 1 then do
      if matchedEntry \== .nil then do
        if matchedEntry["lineCount"] = 1 then do
          if self~storage~preferTombstoneMutation then useFastPhysical = .true
        end
      end
    end
    if useFastPhysical then do
      targetGeneration = self~beginPendingPhysicalMutation("DELETE", matchedEntry["line"], .nil, changes, kept~items)
      ignore = self~storage~tombstonePhysicalLine(matchedEntry["line"])
      ignore = self~setPendingPhysicalPhase("TOMBSTONED")
      ignore = self~recordMutationAtGeneration("DELETE", changes, kept~items, targetGeneration)
      self~clearPendingPhysicalMutation
    end
    else do
      self~storage~writeRows(kept)
      self~recordMutation("DELETE", changes, kept~items)
      if self~engine \== .nil then ignore = self~engine~invalidatePrimaryKeyCache(self~definition~name)
    end

    ignore = self~emitMutationEvent(.DatabaseEventType~AFTER_DELETE, "DELETE", changes, .false)
  end
  return affected

::method compactStorage
  count = self~storage~compact
  if self~engine \== .nil then ignore = self~engine~invalidatePrimaryKeyCache(self~definition~name)
  return count

::method generation
  return self~definition~generation

::method recordMutation private
  use arg operation, changes = .nil, rowCount = .nil
  nextGeneration = self~definition~generation + 1
  raw = .Yaml~new~parseFile(self~path || "/table.yaml")
  raw["generation"] = nextGeneration
  if rowCount \== .nil then raw["rowCount"] = rowCount
  .Yaml~toYamlFile(raw, self~path || "/table.yaml")
  self~definition~generation = nextGeneration
  if rowCount \== .nil then self~definition~rowCount = rowCount

  journalPath = self~path || "/journal"
  call SysMkDir journalPath
  event = .table~new
  event["generation"] = nextGeneration
  event["operation"] = operation
  event["timestamp"] = .DateTime~new~utcIsoDate
  if changes \== .nil then event["changes"] = changes
  fileName = nextGeneration~format(10,0)~strip~changestr(" ", "0") || ".yaml"
  .Yaml~toYamlFile(event, journalPath || "/" || fileName)
  return nextGeneration

/* By the number, not by how it is written (dev12): the fast INSERT, UPDATE and DELETE find a row by this. */
::method primaryKeySignature
  use arg row
  sig = ""
  first = .true
  do name over self~definition~primaryKey
    if \first then sig ||= "1F"x
    v = row[name]
    if v == .nil then v = ""
    else do
      v = self~definition~column(name)~keyOf(v)
    end
    sig ||= v~string
    first = .false
  end
  return sig

::method selectWhereEquals
  use arg column, wanted
  return self~selectWhere(.SQLComparisonPredicate~new(column, "=", wanted))

::method updateWhereEquals
  use arg whereColumn, wanted, assignments
  return self~updateWhere(.SQLComparisonPredicate~new(whereColumn, "=", wanted), assignments)

::method deleteWhereEquals
  use arg whereColumn, wanted
  return self~deleteWhere(.SQLComparisonPredicate~new(whereColumn, "=", wanted))

::method validateConstraints private
  use arg candidate, existingRows, ignoreRowNumber = .nil

  do col over self~definition~columns
    if candidate[col~name] == .nil then do
      if \col~nullable then raise syntax 93.900 additional("NOT NULL constraint failed:" col~name)
    end
  end

  pk = self~definition~primaryKey
  if pk~items > 0 then do
    do name over pk
      if candidate[name] == .nil then raise syntax 93.900 additional("PRIMARY KEY may not contain NULL:" name)
    end
    if self~constraintExists(candidate, existingRows, pk, ignoreRowNumber) then
      raise syntax 93.900 additional("PRIMARY KEY constraint failed")
  end

  do constraint over self~definition~uniqueConstraints
    anyNull = .false
    do name over constraint
      if candidate[name] == .nil then anyNull = .true
    end
    if \anyNull then do
      if self~constraintExists(candidate, existingRows, constraint, ignoreRowNumber) then
        raise syntax 93.900 additional("UNIQUE constraint failed")
    end
  end

::method constraintExists private
  use arg candidate, existingRows, columns, ignoreRowNumber = .nil
  rowNumber = 0
  do row over existingRows
    rowNumber += 1
    skip = .false
    if ignoreRowNumber \== .nil then do
      if rowNumber = ignoreRowNumber then skip = .true
    end
    if \skip then do
      same = .true
      do name over columns
        if candidate[name] == .nil then do
          if row[name] \== .nil then same = .false
        end
        else do
          if row[name] == .nil then same = .false
          else do
            col = self~definition~column(name)
            if \col~compare(row[name], "=", candidate[name]) then same = .false
          end
        end
      end
      if same then return .true
    end
  end
  return .false

::method constraintKey private
  use arg row, columns
  key = .MutableBuffer~new
  do name over columns
    value = row[name]
    if value == .nil then key~append("N;")
    else do
      col = self~definition~column(name)
      text = col~keyOf(col~coerce(value)~string)
      key~append("V" || text~length || ":" || text || ";")
    end
  end
  return key~string

::method validateBatchConstraints private
  use arg existingRows, insertedRows
  pk = self~definition~primaryKey
  uniques = self~definition~uniqueConstraints
  pkSeen = .table~new
  uniqueSeen = .array~new
  do constraint over uniques
    uniqueSeen~append(.table~new)
  end
  do row over existingRows
    do col over self~definition~columns
      if row[col~name] == .nil & \col~nullable then ,
        raise syntax 93.900 additional("NOT NULL constraint failed:" col~name)
    end
    if pk~items > 0 then do
      pkSeen[self~constraintKey(row, pk)] = .true      /* dev23: what is there already is no fault of this INSERT: 'a' and 'A' from before */
    end
    ci = 0
    do constraint over uniques
      ci += 1
      anyNull = .false
      do name over constraint
        if row[name] == .nil then anyNull = .true
      end
      if \anyNull then do
        uniqueSeen[ci][self~constraintKey(row, constraint)] = .true
      end
    end
  end
  do candidate over insertedRows
    do col over self~definition~columns
      if candidate[col~name] == .nil & \col~nullable then ,
        raise syntax 93.900 additional("NOT NULL constraint failed:" col~name)
    end
    if pk~items > 0 then do
      do name over pk
        if candidate[name] == .nil then raise syntax 93.900 additional("PRIMARY KEY may not contain NULL:" name)
      end
      key = self~constraintKey(candidate, pk)
      if pkSeen[key] \== .nil then raise syntax 93.900 additional("PRIMARY KEY constraint failed")
      pkSeen[key] = .true
    end
    ci = 0
    do constraint over uniques
      ci += 1
      anyNull = .false
      do name over constraint
        if candidate[name] == .nil then anyNull = .true
      end
      if \anyNull then do
        key = self~constraintKey(candidate, constraint)
        if uniqueSeen[ci][key] \== .nil then raise syntax 93.900 additional("UNIQUE constraint failed")
        uniqueSeen[ci][key] = .true
      end
    end
  end
  return .true

::method validateChangedConstraints private
  use arg allRows, changedCandidates
  pk = self~definition~primaryKey
  uniques = self~definition~uniqueConstraints
  pkCount = .table~new
  uniqueCount = .array~new
  do constraint over uniques
    uniqueCount~append(.table~new)
  end
  do row over allRows
    if pk~items > 0 then do
      key = self~constraintKey(row, pk)
      if pkCount[key] == .nil then pkCount[key] = 1
      else pkCount[key] = pkCount[key] + 1
    end
    ci = 0
    do constraint over uniques
      ci += 1
      anyNull = .false
      do name over constraint
        if row[name] == .nil then anyNull = .true
      end
      if \anyNull then do
        key = self~constraintKey(row, constraint)
        if uniqueCount[ci][key] == .nil then uniqueCount[ci][key] = 1
        else uniqueCount[ci][key] = uniqueCount[ci][key] + 1
      end
    end
  end
  do candidate over changedCandidates
    do col over self~definition~columns
      if candidate[col~name] == .nil & \col~nullable then ,
        raise syntax 93.900 additional("NOT NULL constraint failed:" col~name)
    end
    if pk~items > 0 then do
      do name over pk
        if candidate[name] == .nil then raise syntax 93.900 additional("PRIMARY KEY may not contain NULL:" name)
      end
      if pkCount[self~constraintKey(candidate, pk)] > 1 then ,
        raise syntax 93.900 additional("PRIMARY KEY constraint failed")
    end
    ci = 0
    do constraint over uniques
      ci += 1
      anyNull = .false
      do name over constraint
        if candidate[name] == .nil then anyNull = .true
      end
      if \anyNull then do
        if uniqueCount[ci][self~constraintKey(candidate, constraint)] > 1 then ,
          raise syntax 93.900 additional("UNIQUE constraint failed")
      end
    end
  end
  return .true

::class ObjectTableMapping public
::attribute tableName
::attribute columns
::attribute identityColumn
::attribute factoryObject
::attribute factoryMessage
::attribute removalPolicy

::method init
  use arg tableName = ""
  self~tableName = tableName
  self~columns = .array~new
  self~identityColumn = ""
  self~factoryObject = .nil
  self~factoryMessage = ""
  self~removalPolicy = ""

::method table
  use arg name
  self~tableName = name
  return self

::method column
  use arg name, typeName, getter, setter = ""
  spec = .table~new
  spec["name"] = name~string
  spec["type"] = typeName~string~translate
  spec["getter"] = getter~string
  spec["setter"] = setter~string
  self~columns~append(spec)
  return self

::method identity
  use arg columnName
  self~identityColumn = columnName~string
  return self

::method columnSpec
  use arg wanted
  do spec over self~columns
    if spec["name"]~caselessEquals(wanted) then return spec
  end
  return .nil

::method factory
  use arg factoryObject, factoryMessage = "newRow"
  self~factoryObject = factoryObject
  self~factoryMessage = factoryMessage~string
  return self

::method removal
  use arg policy
  self~removalPolicy = policy~string~translate
  return self

::class ObjectTableDefinition public
::attribute name
::attribute columns
::attribute columnNames
::attribute primaryKey
::attribute uniqueConstraints
::attribute rowCount

::method init
  use arg mapping, rowCount = 0
  self~name = mapping~tableName
  self~columns = .array~new
  self~columnNames = .array~new
  self~primaryKey = .array~new
  self~uniqueConstraints = .array~new
  self~rowCount = rowCount
  do spec over mapping~columns
    pk = .false
    if mapping~identityColumn \= "" then do
      if spec["name"]~caselessEquals(mapping~identityColumn) then pk = .true
    end
    col = .DatabaseColumn~new(spec["name"], spec["type"], .true, pk, pk)
    self~columns~append(col)
    self~columnNames~append(spec["name"])
    if pk then self~primaryKey~append(spec["name"])
  end

::method canonicalColumn
  use arg wanted
  do col over self~columns
    if col~name~caselessEquals(wanted) then return col~name
  end
  return .nil

::method column
  use arg wanted
  canonical = self~canonicalColumn(wanted)
  if canonical == .nil then return .nil
  do col over self~columns
    if col~name = canonical then return col
  end
  return .nil

::class ObjectTableStorage public
::attribute collection
::attribute mapping
::attribute definition

::method init
  use arg collection, mapping
  self~collection = collection
  self~mapping = mapping
  self~definition = .ObjectTableDefinition~new(mapping, collection~items)

::method locatedRows
  entries = .array~new
  objectIndex = 0
  do object over self~collection
    objectIndex += 1
    values = .table~new
    rawValues = .table~new
    typeNames = .table~new
    do spec over self~mapping~columns
      getter = spec["getter"]
      signal on syntax name getterFailure
      value = object~send(getter)
      signal off syntax
      col = self~definition~column(spec["name"])
      if value == .nil then coerced = .nil
      else coerced = col~coerce(value)
      values[spec["name"]] = coerced
      rawValues[spec["name"]] = value
      typeNames[spec["name"]] = spec["type"]
    end
    entry=.table~new
    entry["object"]=object
    entry["index"]=objectIndex
    entry["row"]=.DatabaseRow~new(values,rawValues,typeNames)
    entries~append(entry)
  end
  self~definition~rowCount = entries~items
  return entries
getterFailure:
  signal off syntax
  raise syntax 93.900 additional("Object table getter failed: " || getter)

::method readRows
  rows=.array~new
  do entry over self~locatedRows
    rows~append(entry["row"])
  end
  return rows

::method freeze
  rows=.array~new
  do row over self~readRows
    rows~append(row~copy)
  end
  return .ObjectSnapshotTableStorage~new(self~definition, rows)

::class ObjectSnapshotTableStorage public
::attribute definition
::attribute rows

::method init
  use arg sourceDefinition, sourceRows
  self~definition = sourceDefinition
  self~rows = .array~new
  do row over sourceRows
    self~rows~append(row~copy)
  end
  self~definition~rowCount = self~rows~items

::method readRows
  out=.array~new
  do row over self~rows
    out~append(row~copy)
  end
  return out

::class ObjectSnapshotDatabaseTable public
::attribute definition
::attribute storage
::attribute generation
::attribute mapping

::method init
  use arg storage, mapping, generation = 0
  self~storage = storage
  self~definition = storage~definition
  self~mapping = mapping
  self~generation = generation

::method readRows
  return self~storage~readRows

::method rowCount
  return self~definition~rowCount

::method isSnapshot
  return .true

::class ObjectDatabaseTable public
::attribute definition
::attribute storage
::attribute mapping
::attribute generation
::attribute engine

::method init
  use arg collection, mapping, engine = .nil
  self~engine = engine
  self~mapping = mapping
  self~storage = .ObjectTableStorage~new(collection, mapping)
  self~definition = self~storage~definition
  self~generation = 0

::method readRows
  return self~storage~readRows

::method rowCount
  return self~readRows~items

::method isSnapshot
  return .false

::method freeze
  return .ObjectSnapshotDatabaseTable~new(self~storage~freeze, self~mapping, self~generation)

::method insertRow
  use arg inputRow
  if self~mapping~factoryObject == .nil then raise syntax 93.900 additional("Object table INSERT requires an explicit mapping factory")
  if self~mapping~factoryMessage = "" then raise syntax 93.900 additional("Object table INSERT factory message is empty")

  values=.table~new
  rawValues=.table~new
  typeNames=.table~new
  do spec over self~mapping~columns
    name=spec["name"]
    col=self~definition~column(name)
    value=inputRow[name]
    if value==.nil then coerced=.nil
    else coerced=col~coerce(value)
    values[name]=coerced
    rawValues[name]=value
    typeNames[name]=spec["type"]
  end
  row=.DatabaseRow~new(values,rawValues,typeNames)

  -- Identity collision check is explicit and happens before factory side effects.
  if self~mapping~identityColumn \= "" then do
    idName=self~definition~canonicalColumn(self~mapping~identityColumn)
    wanted=row[idName]
    do existing over self~storage~readRows
      if existing[idName] == .nil then iterate
      if wanted == .nil then iterate
      if existing[idName]~string = wanted~string then raise syntax 93.900 additional("Object table identity constraint failed:" idName)
    end
  end

  signal on syntax name factoryFailure
  object=self~mapping~factoryObject~send(self~mapping~factoryMessage,row)
  signal off syntax
  if object == .nil then raise syntax 93.900 additional("Object table factory returned NIL")

  -- Prove mapped getters exist before mutating the collection.
  do spec over self~mapping~columns
    if \object~hasMethod(spec["getter"]) then raise syntax 93.900 additional("Factory object lacks mapped getter:" spec["getter"])
  end

  changes=.array~new
  change=.table~new
  change["after"]=row~values~copy
  changes~append(change)
  if self~engine \== .nil then do
    event=.DatabaseEvent~new(.DatabaseEventType~BEFORE_INSERT,self~definition~name,"INSERT",changes,self~engine,.true)
    self~engine~events~dispatch(event)
    if event~vetoed then raise syntax 93.900 additional(event~vetoMessage)
  end

  self~storage~collection~append(object)
  self~generation += 1
  self~definition~rowCount = self~storage~collection~items

  if self~engine \== .nil then do
    event=.DatabaseEvent~new(.DatabaseEventType~AFTER_INSERT,self~definition~name,"INSERT",changes,self~engine,.false)
    signal on syntax name insertAfterIgnored
    self~engine~events~dispatch(event)
    signal off syntax
  end
  return 1
factoryFailure:
  signal off syntax
  raise syntax 93.900 additional("Object table factory failed")
insertAfterIgnored:
  signal off syntax
  return 1

::method deleteWhere
  use arg predicate
  if self~mapping~removalPolicy \= "ARRAY_DELETE" then raise syntax 93.900 additional("Object table DELETE requires ARRAY_DELETE removal policy")

  targets=.array~new
  changes=.array~new
  do entry over self~storage~locatedRows
    row=entry["row"]
    matched=.true
    if predicate \== .nil then matched=(predicate~evaluate(row,self~definition) == .true)
    if matched then do
      targets~append(entry)
      change=.table~new
      change["before"]=row~values~copy
      changes~append(change)
    end
  end
  if targets~items=0 then return 0

  if self~engine \== .nil then do
    event=.DatabaseEvent~new(.DatabaseEventType~BEFORE_DELETE,self~definition~name,"DELETE",changes,self~engine,.true)
    self~engine~events~dispatch(event)
    if event~vetoed then raise syntax 93.900 additional(event~vetoMessage)
  end

  -- Delete descending indexes so earlier removals never shift later targets.
  do i=targets~items to 1 by -1
    entry=targets[i]
    ignore=self~storage~collection~delete(entry["index"])
  end
  self~generation += 1
  self~definition~rowCount = self~storage~collection~items

  if self~engine \== .nil then do
    event=.DatabaseEvent~new(.DatabaseEventType~AFTER_DELETE,self~definition~name,"DELETE",changes,self~engine,.false)
    signal on syntax name deleteAfterIgnored
    self~engine~events~dispatch(event)
    signal off syntax
  end
  return targets~items
deleteAfterIgnored:
  signal off syntax
  return targets~items

::method updateWhere
  use arg predicate, assignments
  normalized=.table~new
  do key over assignments
    canonical=self~definition~canonicalColumn(key)
    if canonical==.nil then raise syntax 93.900 additional("Unknown object column:" key)
    spec=self~mapping~columnSpec(canonical)
    if spec["setter"]="" then raise syntax 93.900 additional("Object column is read-only:" canonical)
    normalized[canonical]=self~definition~column(canonical)~coerce(assignments[key])
  end

  targets=.array~new
  changes=.array~new
  do entry over self~storage~locatedRows
    row=entry["row"]
    matched=.true
    if predicate \== .nil then matched=(predicate~evaluate(row,self~definition) == .true)
    if matched then do
      candidate=row~copy
      do key over normalized
        candidate[key]=normalized[key]
      end
      target=.table~new; target["object"]=entry["object"]; target["before"]=row; target["after"]=candidate
      targets~append(target)
      change=.table~new; change["before"]=row~values~copy; change["after"]=candidate~values~copy
      changes~append(change)
    end
  end
  if targets~items=0 then return 0

  -- Validate all mapped setters before the first side effect.
  do target over targets
    object=target["object"]
    do key over normalized
      spec=self~mapping~columnSpec(key)
      if \object~hasMethod(spec["setter"]) then raise syntax 93.900 additional("Mapped object setter not found:" spec["setter"])
    end
  end

  if self~engine \== .nil then do
    event=.DatabaseEvent~new(.DatabaseEventType~BEFORE_UPDATE,self~definition~name,"UPDATE",changes,self~engine,.true)
    self~engine~events~dispatch(event)
    if event~vetoed then raise syntax 93.900 additional(event~vetoMessage)
  end

  do target over targets
    object=target["object"]
    after=target["after"]
    do key over normalized
      spec=self~mapping~columnSpec(key)
      signal on syntax name setterFailure
      object~send(spec["setter"],after[key])
      signal off syntax
    end
  end

  self~generation += 1
  if self~engine \== .nil then do
    event=.DatabaseEvent~new(.DatabaseEventType~AFTER_UPDATE,self~definition~name,"UPDATE",changes,self~engine,.false)
    signal on syntax name afterIgnored
    self~engine~events~dispatch(event)
    signal off syntax
  end
  return targets~items
setterFailure:
  signal off syntax
  raise syntax 93.900 additional("Object table setter failed")
afterIgnored:
  signal off syntax
  return targets~items

::class ObjectQueryPatternLog public
::method record
  return 0
::method recordJoin
  return 0
::method candidates
  return .array~new
::method joinCandidates
  return .array~new

::class ObjectUnsupportedTransaction public
::method execute
  rs=.DatabaseResult~new(.DatabaseOperationType~STATEMENT)
  return rs~fail(.Error~SQLUNSUPPORTED,"Transactions over live object tables require a unit-of-work model")
::method query
  forward message "EXECUTE"
::method commit
  rs=.DatabaseResult~new(.DatabaseOperationType~COMMIT)
  return rs~fail(.Error~SQLUNSUPPORTED,"Transactions over live object tables require a unit-of-work model")
::method rollback
  rs=.DatabaseResult~new(.DatabaseOperationType~ROLLBACK)
  return rs~fail(.Error~SQLUNSUPPORTED,"No object-table transaction was started")

::class ObjectDatabaseEngine subclass NoSQLAlchemyObject public
::attribute tables
::attribute queryLog
::attribute events

::method init
  use arg alchemySealer = .nil, alchemyAuthority = .nil
  self~init:super("OBJECT_ENGINE", alchemySealer, alchemyAuthority)
  self~registerNoSQLMethod("REGISTER", "register a live object relation", "MUTATE")
  self~registerNoSQLMethod("REGISTERSNAPSHOT", "register a frozen object relation", "MUTATE")
  self~registerNoSQLMethod("SELECTWHERE", "query object relations with a predicate", "READ")
  self~registerNoSQLMethod("TRANSACTION", "return the object-relation unit-of-work boundary", "READ")
  self~tables = .table~new
  self~queryLog = .ObjectQueryPatternLog~new
  self~events = .DatabaseEventRegistry~new("OBJECT")

::method register
  use arg name, collection, mapping
  if mapping == .nil then return .false
  if mapping~tableName = "" then mapping~tableName = name
  self~tables[name~translate] = .ObjectDatabaseTable~new(collection, mapping, self)
  return .true

::method registerSnapshot
  use arg name, collection, mapping
  if mapping == .nil then return .false
  if mapping~tableName = "" then mapping~tableName = name
  live = .ObjectDatabaseTable~new(collection, mapping, self)
  self~tables[name~translate] = live~freeze
  return .true

::method snapshotTable
  use arg sourceName, snapshotName
  source=self~table(sourceName)
  if source==.nil then return .false
  if source~isSnapshot then do
    self~tables[snapshotName~translate]=source
    return .true
  end
  self~tables[snapshotName~translate]=source~freeze
  return .true

::method table
  use arg name
  return self~tables[name~translate]

::method version
  v = .NoSQLServerVersionInfo~new(0)
  v~engine = "OBJECT"
  v~storage = "LIVE_OBJECTS"
  filtered=.array~new
  do feature over v~features
    upper=feature~translate
    if upper~startsWith("TRANSACTION") then iterate
    if upper="SAVEPOINTS" then iterate
    if upper~startsWith("PREPARED_") then iterate
    filtered~append(feature)
  end
  v~features=filtered
  return v

::method transaction
  return .ObjectUnsupportedTransaction~new

::method mutationGraph
  return .nil

::method queryPatternLog
  return self~queryLog

::method tableRowCount
  use arg tableName
  t = self~table(tableName)
  if t == .nil then return .nil
  return t~rowCount

::method currentIndexCandidateCount
  return .nil

::method joinMapSnapshot
  return .nil

::method selectAll
  use arg tableName
  return self~selectWhere(tableName, .nil)

::method selectWhere
  use arg tableName, predicate
  rs = .DatabaseResult~new(.DatabaseOperationType~SELECT)
  t = self~table(tableName)
  if t == .nil then return rs~fail(.Error~NOTFOUND, "Table not found:" tableName)
  allRows = t~readRows
  found = .array~new
  do row over allRows
    if predicate == .nil then found~append(row)
    else if predicate~evaluate(row, t~definition) == .true then found~append(row)
  end
  rs~rows = found
  rs~affectedRows = found~items
  rs~rowsScanned = allRows~items
  rs~accessPath = "OBJECT_TABLE_SCAN"
  rs~snapshotGeneration = t~generation
  return rs

::method selectJoin
  use arg leftTableName, leftColumn, rightTableName, rightColumn
  rs = .DatabaseResult~new(.DatabaseOperationType~SELECT)
  left = self~table(leftTableName); right = self~table(rightTableName)
  if left == .nil then return rs~fail(.Error~NOTFOUND,"Table not found:" leftTableName)
  if right == .nil then return rs~fail(.Error~NOTFOUND,"Table not found:" rightTableName)
  lc = left~definition~canonicalColumn(leftColumn); rc = right~definition~canonicalColumn(rightColumn)
  if lc == .nil | rc == .nil then return rs~fail(.Error~SCHEMAERROR,"Unknown join column")
  leftRows=left~readRows; rightRows=right~readRows
  buckets=.table~new
  do row over rightRows
    value=row[rc]
    if value==.nil then iterate
    arr=buckets[value~string]
    if arr==.nil then arr=.array~new
    arr~append(row); buckets[value~string]=arr
  end
  out=.array~new
  do lrow over leftRows
    value=lrow[lc]
    if value==.nil then iterate
    matches=buckets[value~string]
    if matches==.nil then iterate
    do rrow over matches
      out~append(self~qualifiedJoinRow(left,lrow,right,rrow))
    end
  end
  rs~rows=out; rs~affectedRows=out~items
  rs~rowsScanned=leftRows~items+rightRows~items
  rs~accessPath="OBJECT_JOIN_SCAN"
  return rs

::method selectJoinWithSidePredicate
  use arg leftTableName,leftColumn,rightTableName,rightColumn,side,predicate
  -- v0.53 correctness-first: materialize join then evaluate qualified predicate
  rs=self~selectJoin(leftTableName,leftColumn,rightTableName,rightColumn)
  if rs~status \= .Error~SUCCESS then return rs
  left=self~table(leftTableName); right=self~table(rightTableName)
  entries=.array~new
  e=.table~new; e["definition"]=left~definition; e["alias"]=left~definition~name; entries~append(e)
  e=.table~new; e["definition"]=right~definition; e["alias"]=right~definition~name; entries~append(e)
  relation=.SQLAliasRelationDefinition~new(entries)
  out=.array~new
  do row over rs~rows
    if predicate~evaluate(row,relation) == .true then out~append(row)
  end
  rs~rows=out; rs~affectedRows=out~items; rs~accessPath="OBJECT_JOIN_PREFILTER_SCAN"
  return rs

::method selectCrossJoin
  use arg leftTableName,rightTableName
  rs=.DatabaseResult~new(.DatabaseOperationType~SELECT)
  left=self~table(leftTableName); right=self~table(rightTableName)
  if left==.nil | right==.nil then return rs~fail(.Error~NOTFOUND,"Cross join table not found")
  leftRows=left~readRows; rightRows=right~readRows; out=.array~new
  do lrow over leftRows
    do rrow over rightRows
      out~append(self~qualifiedJoinRow(left,lrow,right,rrow))
    end
  end
  rs~rows=out; rs~affectedRows=out~items; rs~rowsScanned=leftRows~items+rightRows~items; rs~accessPath="OBJECT_CROSS_SCAN"
  return rs

::method selectCrossJoinWithSidePredicate
  use arg leftTableName,rightTableName,side,predicate
  rs=self~selectCrossJoin(leftTableName,rightTableName)
  return rs

::method qualifiedJoinRow private
  use arg left,leftRow,right,rightRow
  values=.table~new
  do col over left~definition~columns
    values[left~definition~name || "." || col~name]=leftRow[col~name]
  end
  do col over right~definition~columns
    values[right~definition~name || "." || col~name]=rightRow[col~name]
  end
  return .DatabaseRow~new(values)

::method insert
  use arg tableName, values
  rs=.DatabaseResult~new(.DatabaseOperationType~INSERT)
  t=self~table(tableName)
  if t==.nil then return rs~fail(.Error~NOTFOUND,"Table not found:" tableName)
  if t~isSnapshot then return rs~fail(.Error~SQLUNSUPPORTED,"Object snapshot tables are read-only")
  signal on syntax name objectInsertError
  rs~affectedRows=t~insertRow(values)
  signal off syntax
  return rs
objectInsertError:
  conditionObject=condition("O"); signal off syntax
  messageText=conditionObject["MESSAGE"]
  if messageText==.nil | messageText="" then messageText=conditionObject["ADDITIONAL"]
  if messageText==.nil then messageText="Object INSERT failed"
  return rs~fail(.Error~STATEMENTFAILED,messageText~string)

::method insertMany
  use arg tableName, rows
  rs=.DatabaseResult~new(.DatabaseOperationType~INSERT)
  return rs~fail(.Error~SQLUNSUPPORTED,"Object-table multi-row INSERT requires an atomic factory batch contract")
::method updateWhere
  use arg tableName,predicate,assignments
  rs=.DatabaseResult~new(.DatabaseOperationType~UPDATE)
  t=self~table(tableName)
  if t==.nil then return rs~fail(.Error~NOTFOUND,"Table not found:" tableName)
  if t~isSnapshot then return rs~fail(.Error~SQLUNSUPPORTED,"Object snapshot tables are read-only")
  signal on syntax name objectUpdateError
  rs~affectedRows=t~updateWhere(predicate,assignments)
  signal off syntax
  return rs
objectUpdateError:
  conditionObject=condition("O"); signal off syntax
  messageText=conditionObject["MESSAGE"]
  if messageText==.nil | messageText="" then messageText=conditionObject["ADDITIONAL"]
  if messageText==.nil then messageText="Object UPDATE failed"
  return rs~fail(.Error~STATEMENTFAILED,messageText~string)
::method deleteWhere
  use arg tableName,predicate
  rs=.DatabaseResult~new(.DatabaseOperationType~DELETE)
  t=self~table(tableName)
  if t==.nil then return rs~fail(.Error~NOTFOUND,"Table not found:" tableName)
  if t~isSnapshot then return rs~fail(.Error~SQLUNSUPPORTED,"Object snapshot tables are read-only")
  signal on syntax name objectDeleteError
  rs~affectedRows=t~deleteWhere(predicate)
  signal off syntax
  return rs
objectDeleteError:
  conditionObject=condition("O"); signal off syntax
  messageText=conditionObject["MESSAGE"]
  if messageText==.nil | messageText="" then messageText=conditionObject["ADDITIONAL"]
  if messageText==.nil then messageText="Object DELETE failed"
  return rs~fail(.Error~STATEMENTFAILED,messageText~string)
::method createTable
  rs=.DatabaseResult~new(.DatabaseOperationType~CREATE_TABLE)
  return rs~fail(.Error~SQLUNSUPPORTED,"DDL does not create ooRexx classes")
::method dropTable
  rs=.DatabaseResult~new(.DatabaseOperationType~DROP_TABLE)
  return rs~fail(.Error~SQLUNSUPPORTED,"DDL does not destroy ooRexx classes")




/*
 * v0.73 JSON relation provider
 *
 * JSON remains a structured document.  SQL sees only projections explicitly
 * registered by the caller; nested objects/arrays are never recursively
 * flattened by NoSQLServer.  A projected object/array is carried as canonical
 * JSON text at that explicit projection boundary.
 */
::class JsonColumnProjection public
::attribute name
::attribute path
::attribute type
::attribute nullable
::attribute textMode

::method init
  use arg name, path, type = "VARCHAR", nullable = .true, textMode = "CLASSIC"
  self~name = name~string
  self~path = path~string
  self~type = type~string~translate
  self~nullable = nullable
  self~textMode = textMode~string~translate

/*
 * Deliberately small JSONPath subset used only at the explicit relational
 * projection boundary: $, .member, [index], and [*] for row selection.
 * JSON array indexes are zero-based; ooRexx arrays are one-based internally.
 */
::class JsonProjectionPath public
::method validate class
  use arg path, wildcardAllowed = .false
  if path == .nil then return .false
  text = path~string
  if text = "" | text~left(1) \= "$" then return .false
  i = 2
  do while i <= text~length
    ch = text~substr(i, 1)
    if ch = "." then do
      i += 1
      start = i
      do while i <= text~length
        c = text~substr(i, 1)
        if c = "." | c = "[" then leave
        i += 1
      end
      if i = start then return .false
    end
    else if ch = "[" then do
      close = text~pos("]", i + 1)
      if close = 0 then return .false
      inner = text~substr(i + 1, close - i - 1)
      if inner = "*" then do
        if \wildcardAllowed then return .false
      end
      else do
        if \datatype(inner, "W") then return .false
        if inner < 0 then return .false
      end
      i = close + 1
    end
    else return .false
  end
  return .true

::method resolve class
  use arg root, path
  if \self~validate(path, .false) then raise syntax 93.900 additional("Invalid JSON projection path:" path)
  current = root
  text = path~string
  i = 2
  do while i <= text~length
    ch = text~substr(i, 1)
    if ch = "." then do
      i += 1
      start = i
      do while i <= text~length
        c = text~substr(i, 1)
        if c = "." | c = "[" then leave
        i += 1
      end
      name = text~substr(start, i - start)
      if current == .nil then return .nil
      if \current~isA(.Directory) then return .nil
      current = current[name]
    end
    else if ch = "[" then do
      close = text~pos("]", i + 1)
      inner = text~substr(i + 1, close - i - 1)
      if current == .nil then return .nil
      if \current~isA(.Array) then return .nil
      index = inner + 1
      if index < 1 | index > current~items then return .nil
      current = current[index]
      i = close + 1
    end
  end
  return current

::method resolveRows class
  use arg root, path
  if \self~validate(path, .true) then raise syntax 93.900 additional("Invalid JSON row path:" path)
  current = .array~of(root)
  text = path~string
  i = 2
  lastWasWildcard = .false
  do while i <= text~length
    ch = text~substr(i, 1)
    next = .array~new
    if ch = "." then do
      i += 1
      start = i
      do while i <= text~length
        c = text~substr(i, 1)
        if c = "." | c = "[" then leave
        i += 1
      end
      name = text~substr(start, i - start)
      do item over current
        if item == .nil then iterate
        if \item~isA(.Directory) then iterate
        value = item[name]
        if value \== .nil then next~append(value)
      end
      lastWasWildcard = .false
    end
    else if ch = "[" then do
      close = text~pos("]", i + 1)
      inner = text~substr(i + 1, close - i - 1)
      if inner = "*" then do
        do item over current
          if item == .nil then iterate
          if \item~isA(.Array) then iterate
          do value over item
            next~append(value)
          end
        end
        lastWasWildcard = .true
      end
      else do
        index = inner + 1
        do item over current
          if item == .nil then iterate
          if \item~isA(.Array) then iterate
          if index >= 1 & index <= item~items then next~append(item[index])
        end
        lastWasWildcard = .false
      end
      i = close + 1
    end
    current = next
  end
  -- Convenience: a row path resolving to one array implies its members.
  if \lastWasWildcard & current~items = 1 then do
    only = current[1]
    if only~isA(.Array) then do
      expanded = .array~new
      do value over only
        expanded~append(value)
      end
      return expanded
    end
  end
  return current

::method relationalValue class
  use arg value
  if value == .nil then return .nil
  if value~isA(.JsonBoolean) then do
    if value~value then return "TRUE"
    return "FALSE"
  end
  if value~isA(.Directory) | value~isA(.Array) then return .json~toJSON(value)
  return value~string

::class JsonDatabaseTable public
::attribute path
::attribute rowPath
::attribute projections
::attribute definition
::attribute generation

::method init
  use arg path, name, rowPath, projections
  self~path = path
  self~rowPath = rowPath
  self~projections = projections
  self~generation = 0

  raw = .table~new
  raw["name"] = name
  raw["generation"] = 0
  raw["columns"] = .array~new
  do projection over projections
    c = .table~new
    c["name"] = projection~name
    c["type"] = projection~type
    c["nullable"] = projection~nullable
    c["textMode"] = projection~textMode
    raw["columns"]~append(c)
  end
  self~definition = .TableDefinition~new(raw)

::method readRows
  document = .json~fromJsonFile(self~path)
  sourceRows = .JsonProjectionPath~resolveRows(document, self~rowPath)
  rows = .array~new
  do sourceRow over sourceRows
    values = .table~new
    rawValues = .table~new
    typeNames = .table~new
    do projection over self~projections
      raw = .JsonProjectionPath~resolve(sourceRow, projection~path)
      value = .JsonProjectionPath~relationalValue(raw)
      values[projection~name] = value
      rawValues[projection~name] = value
      typeNames[projection~name] = projection~type
    end
    projected = .DatabaseRow~new(values, rawValues, typeNames)
    rows~append(self~definition~coerceRow(projected))
  end
  return rows

::method rowCount
  return self~readRows~items

::class JsonDatabaseEngine subclass NoSQLAlchemyObject public
::attribute path
::attribute tables
::attribute queryLog

::method init
  use arg path, alchemySealer = .nil, alchemyAuthority = .nil
  self~init:super("JSON_ENGINE", alchemySealer, alchemyAuthority)
  self~registerNoSQLMethod("REGISTERPROJECTION", "register an explicit JSON relational projection", "MUTATE")
  self~registerNoSQLMethod("EXECUTE", "execute SQL against JSON projections", "READ")
  self~registerNoSQLMethod("QUERY", "query JSON projections", "READ")
  self~path = path
  self~tables = .table~new
  self~queryLog = .NullQueryPatternLog~new

::method registerProjection
  use arg name, rowPath, projections
  if name == .nil | name~string~strip = "" then return .false
  if rowPath == .nil | \ .JsonProjectionPath~validate(rowPath, .true) then return .false
  if projections == .nil | \projections~isA(.array) | projections~items = 0 then return .false
  do projection over projections
    if \projection~isA(.JsonColumnProjection) then return .false
    if \.JsonProjectionPath~validate(projection~path, .false) then return .false
  end
  key = name~string~translate
  self~tables[key] = .JsonDatabaseTable~new(self~path, name~string, rowPath~string, projections)
  return .true

::method table
  use arg name
  return self~tables[name~string~translate]

::method tableNames
  names = .array~new
  do key over self~tables~allIndexes
    names~append(self~tables[key]~definition~name)
  end
  return names

::method readCatalog
  catalog = .table~new
  catalog["tables"] = self~tableNames
  return catalog

::method tableRowCount
  use arg name
  t = self~table(name)
  if t == .nil then return .nil
  return t~rowCount

::method queryPatternLog
  return self~queryLog

::method currentIndexCandidateCount
  return .nil

::method joinMapSnapshot
  return .nil

::method selectAll
  use arg tableName
  return self~selectWhere(tableName, .nil)

::method selectWhere
  use arg tableName, predicate
  rs = .DatabaseResult~new(.DatabaseOperationType~SELECT)
  t = self~table(tableName)
  if t == .nil then return rs~fail(.Error~NOTFOUND, "JSON projection not found:" tableName)
  signal on syntax name jsonReadError
  allRows = t~readRows
  signal off syntax
  found = .array~new
  do row over allRows
    if predicate == .nil then found~append(row)
    else if predicate~evaluate(row, t~definition) == .true then found~append(row)
  end
  rs~rows = found
  rs~affectedRows = found~items
  rs~rowsScanned = allRows~items
  rs~accessPath = "JSON_PROJECTION_SCAN"
  return rs
jsonReadError:
  conditionObject = condition("O"); signal off syntax
  messageText = conditionObject["MESSAGE"]
  if messageText == .nil | messageText = "" then messageText = conditionObject["ADDITIONAL"]
  if messageText == .nil then messageText = "JSON projection read failed"
  return rs~fail(.Error~STORAGEERROR, messageText~string)

::method execute
  use arg sqlText
  return .NoSQLServerSQL~new(self, self~noSQLAlchemySealer, self~noSQLAlchemyAuthority)~execute(sqlText)

::method query
  use arg sqlText
  return self~execute(sqlText)

::method version
  v = .NoSQLServerVersionInfo~new(0)
  v~engine = "JSON"
  v~storage = "JSON_READ_ONLY"
  v~features = .array~of("JSON_EXPLICIT_RELATION_PROJECTION", "JSON_NESTED_PATH_PROJECTION", "DATABASE_CORE_V034_RELATIONAL_SOURCE")
  return v

::class SQLiteDatabaseTable public
::attribute definition
::attribute nativeDatabase
::attribute nativeTable
::attribute generation

::method init
  use arg nativeDatabase, nativeTable, rawDefinition
  self~nativeDatabase = nativeDatabase
  self~nativeTable = nativeTable
  self~definition = .TableDefinition~new(rawDefinition)
  self~generation = 0

::method placed private                     /* dev23: 2.5 in a DECIMAL(7,2) is 2.50 */
  expose decimals
  use strict arg values
  if \var("decimals") then do; decimals = .array~new; do c over self~definition~columns; if c~precision \== .nil & c~type == "DECIMAL" then decimals~append(c); end; end
  do c over decimals
    v = values[c~name]; if v == .nil then iterate; v = v~string; if \datatype(v, "N") then iterate; numeric digits 50; w = format(v, , c~scale)~strip; if abs(w - v) <= abs(v) * 1e-13 then values[c~name] = w      /* the file has 0.83 as 0.82999999999999996 */
  end

::method readRows
  nativeRows = self~nativeDatabase~rows(self~definition~name)
  rows = .array~new
  do nativeRow over nativeRows
    values = .table~new
    do name over nativeRow~allIndexes
      values[name] = nativeRow[name]
    end
    self~placed(values); rows~append(.DatabaseRow~new(values))
  end
  return rows

::method readRowByRowid
  -- Candidate by rowid from the same immutable native SQLite snapshot.
  use strict arg rowid
  nativeRow = self~nativeDatabase~rowByRowid(self~definition~name, rowid)
  if nativeRow == .nil then return .nil
  values = .table~new
  do name over nativeRow~allIndexes
    values[name] = nativeRow[name]
  end
  self~placed(values); return .DatabaseRow~new(values)

/* the rows with these rowids, in the order asked, without those that are not there */
::method readRowsByRowids
  use strict arg rowids
  rows = .array~new
  do nativeRow over self~nativeDatabase~rowsByRowids(self~definition~name, rowids)
    values = .table~new
    do name over nativeRow~allIndexes
      values[name] = nativeRow[name]
    end
    self~placed(values); rows~append(.DatabaseRow~new(values))
  end
  return rows

::method rowCount
  if self~nativeTable~withoutRowid then return .nil
  count = self~definition~rowCount
  if count == .nil then do
    count = self~nativeDatabase~rowCount(self~definition~name)
    self~definition~rowCount = count
  end
  return count


::class SQLiteDatabaseEngine subclass NoSQLAlchemyObject public
::attribute path
::attribute tables
::attribute queryLog
::attribute nativeDatabase

::method init
  use arg path, alchemySealer = .nil, alchemyAuthority = .nil
  self~init:super("SQLITE_ENGINE", alchemySealer, alchemyAuthority)
  self~registerNoSQLMethod("EXECUTE", "execute read-only SQL against native SQLite relations", "READ")
  self~registerNoSQLMethod("QUERY", "query native SQLite relations", "READ")
  self~path = path
  self~tables = .table~new
  self~queryLog = .NullQueryPatternLog~new
  self~nativeDatabase = .SQLiteNativeDatabase~new(path)
  self~discover

/* rowids in the order of a scan, each once */
::method inScanOrder
  use strict arg rowids
  out = .array~new
  previous = ""
  do rowid over rowids~stableSortWith(.NumericComparator~new(20))
    if rowid \== previous then out~append(rowid)
    previous = rowid
  end
  return out

/* Which rows can make a predicate true, as far as SQLite's own order can say (dev13): an array of the rowids
   and the name of the access path, or .nil for "read them all". SQLite orders its keys by its own rules and
   NoSQLServer compares by others: DECIMAL to nine digits, texts without the blanks at their ends. So the
   ranges are made wide enough for both, and the caller evaluates the whole predicate on each row. */
::method rowidPlan
  use strict arg t, predicate
  if predicate == .nil then return .nil
  if t~nativeTable~withoutRowid then return .nil
  signal on syntax name readThemAll      /* what is wrong here is reported by the scan */
  native = t~nativeDatabase
  estimate = native~estimatedRows(t~nativeTable)
  if estimate <= 20 then return .nil
  limit = self~candidateLimit(estimate)
  path = .array~of("SQLITE_NATIVE_ROWID_RANGE")
  rowids = self~candidateRowids(t, predicate, limit, path)
  if rowids == .nil then return .nil
  return .array~of(rowids, path[1])
readThemAll:
  return .nil

/* with more candidates than this a scan is quicker: a row by its rowid costs several times as much */
::method candidateLimit
  use strict arg estimate
  return max(10, estimate % 5)

::method candidateRowids private
  use strict arg t, predicate, limit, path
  if predicate~isA(.SQLLogicalPredicate) then do
    one = self~candidateRowids(t, predicate~left, limit, path)
    if predicate~operator = "OR" then do
      if one == .nil then return .nil
      two = self~candidateRowids(t, predicate~right, limit, path)
      if two == .nil then return .nil
      if one~items + two~items > limit then return .nil
      return one~union(two)
    end
    if predicate~operator \= "AND" then return .nil
    if one \== .nil then if one~items <= 10 then return one
    two = self~candidateRowids(t, predicate~right, limit, path)
    if one == .nil then return two
    if two == .nil then return one
    if two~items < one~items then return two
    return one
  end
  reference = .nil
  tests = .array~new      /* an operator and a value each; the rows of any of them are wanted */
  select
    when predicate~isA(.SQLComparisonPredicate) then do
      reference = predicate~column
      tests~append(.array~of(predicate~operator, predicate~value))
    end
    when predicate~isA(.SQLInPredicate) then do
      if predicate~negate | \predicate~leftExpression~isA(.SQLColumnValueExpression) then return .nil
      if predicate~items~items > limit then return .nil
      reference = predicate~leftExpression~reference
      do item over predicate~items
        if \item~isA(.SQLLiteralValueExpression) then return .nil
        if item~value \== .nil then tests~append(.array~of("=", item~value))
      end
    end
    when predicate~isA(.SQLBetweenPredicate) then do
      if \predicate~valueExpression~isA(.SQLColumnValueExpression) then return .nil
      if \predicate~lowExpression~isA(.SQLLiteralValueExpression) | \predicate~highExpression~isA(.SQLLiteralValueExpression) then return .nil
      reference = predicate~valueExpression~reference
      tests~append(.array~of("BETWEEN", predicate~lowExpression~value, predicate~highExpression~value))
    end
    when predicate~isA(.SQLLikePredicate) then do
      if \predicate~valueExpression~isA(.SQLColumnValueExpression) | \predicate~patternExpression~isA(.SQLLiteralValueExpression) then return .nil
      reference = predicate~valueExpression~reference
      tests~append(.array~of("LIKE", predicate~patternExpression~value))
    end
    otherwise return .nil
  end
  column = t~definition~canonicalColumn(reference)
  if column == .nil then return .nil
  type = t~definition~column(column)~type
  ranges = .array~new
  do test over tests
    if test[2] == .nil then return .nil
    more = self~rangesFor(type, test)
    if more == .nil then return .nil
    ranges~appendAll(more)
  end
  native = t~nativeDatabase
  out = .array~new
  do c over t~nativeTable~columns
    if \c~rowidAlias | \c~name~caselessEquals(column) then iterate
    do range over ranges
      if range[1] > 1 then iterate      /* a rowid is a number */
      more = native~rowidsBetween(t~nativeTable, range[2], range[4], limit - out~items)
      if more == .nil then return .nil
      out~appendAll(more)
    end
    return out
  end
  index = self~indexOn(t, column)
  if index == .nil then return .nil
  path[1] = "SQLITE_NATIVE_INDEX_SEEK"
  do range over ranges
    wanted = .SQLiteIndexRange~new(range[1], range[2], range[3], range[4])
    do c over t~nativeTable~columns; if c~name~caselessEquals(column) then wanted~rtrim = c~collation == "RTRIM"; end
    more = native~indexRowids(index, wanted, limit - out~items)
    if more == .nil then return .nil
    out~appendAll(more)
  end
  return out

::method indexOn private
  use strict arg t, column
  do index over t~nativeTable~indexes
    if index~columns~items = 0 then iterate
    if \index~columns[1]~caselessEquals(column) then iterate
    if t~nativeDatabase~indexFits(t~nativeTable, index) then return index
  end
  return .nil

/* The ranges of an index in which every value lies that can pass a test, or .nil if that is not known. Each is
   the kind and value of its low end and of its high end; see SQLiteIndexRange for the kinds. */
::method rangesFor private
  numeric digits 50
  use strict arg type, test
  operator = test[1]
  value = test[2]~string
  numbers = .array~of(1, .nil, 1, .nil)
  others = .array~of(2, .nil, 3, .nil)      /* texts and blobs */
  if type = "INTEGER" | type = "DECIMAL" then do
    if operator = "LIKE" then return .nil
    if \datatype(value, "N") then return .nil
    if type = "INTEGER" & operator \= "BETWEEN" & \.NoSQLIntegerSupport~isInteger(value) then return .nil
    low = value + 0
    high = low
    if operator = "BETWEEN" then do
      if test[3] == .nil then return .nil
      if \datatype(test[3]~string, "N") then return .nil
      high = test[3]~string + 0
    end
    if type = "DECIMAL" | operator = "BETWEEN" then do      /* compared to nine digits */
      low = low - abs(low) * 1e-7
      high = high + abs(high) * 1e-7
    end
    select
      when operator = "=" | operator = "BETWEEN" then nop
      when operator = "<" | operator = "<=" then low = .nil
      when operator = ">" | operator = ">=" then high = .nil
      otherwise return .nil
    end
    /* a text in such a column makes the scan report an error: read it here too */
    return .array~of(.array~of(1, low, 1, high), others)
  end
  if type = "GEOMETRY" | type = "BOOLEAN" then return .nil
  if operator = "=" then do
    out = .array~of(.array~of(2, value, 2, value))
    if datatype(value, "N") then do      /* a number is compared by how it is written */
      low = value - abs(value) * 1e-7
      high = value + abs(value) * 1e-7
      out~append(.array~of(1, low, 1, high))
    end
    if value~length // 2 = 0 & value~verify("0123456789ABCDEF") = 0 then out~append(.array~of(3, x2c(value), 3, x2c(value)))      /* and a blob by its hex digits */
    return out
  end
  if operator = "LIKE" then do
    stop = value~verify("%_ " || "09"x, "M")
    start = value
    if stop > 0 then start = value~left(stop - 1)
    if start == "" then return .nil
    return .array~of(.array~of(2, start, 2, self~textAfter(start)), numbers, .array~of(3, .nil, 3, .nil))
  end
  high = value
  if operator = "BETWEEN" then do
    if test[3] == .nil then return .nil
    high = test[3]~string
  end
  low = value      /* dev23: texts are compared by their characters, as the index has them; before, blanks before a text did not count and two texts of digits were numbers */
  select
    when operator = "BETWEEN" then nop
    when operator = "<" | operator = "<=" then low = .nil
    when operator = ">" | operator = ">=" then high = .nil
    otherwise return .nil
  end
  return .array~of(.array~of(2, low, 2, high), numbers, .array~of(3, .nil, 3, .nil))

/* the first text above all that begin with this one, or .nil if there is none */
::method textAfter private
  use strict arg text
  do i = text~length to 1 by -1
    byte = c2d(text~substr(i, 1))
    if byte < 255 then return text~left(i - 1) || d2c(byte + 1)
  end
  return .nil

/* the indexes that somebody made, by name, with their table and plain columns */
::method nativeIndexes
  out = .array~new
  do t over self~nativeDatabase~schema
    do index over t~indexes
      if index~sql == .nil | index~name~upper~startsWith("__NOSQL_") then iterate
      entry = .table~new
      entry["name"] = index~name
      entry["table"] = t~name
      entry["columns"] = index~columns
      entry["unique"] = index~sql~string~upper~space~startsWith("CREATE UNIQUE")
      out~append(entry)
    end
  end
  return out

/* may a provider's rowids be used now? See SQLiteWritableDatabaseEngine. */
::method providerIndexUsable
  return .true

::method refreshNative
  -- Required following any committed native SQLite mutation. The native reader
  -- holds an immutable schema snapshot and an original header/page count.
  ignored = stream(self~path, "c", "close")
  self~nativeDatabase = .SQLiteNativeDatabase~new(self~path)
  self~tables = .table~new
  return self~discover

::method sqliteType private
  use arg declaredType
  upper = declaredType~translate
  if upper~pos("INT") > 0 then return "INTEGER"
  if upper~pos("REAL") > 0 | upper~pos("FLOA") > 0 | upper~pos("DOUB") > 0 | upper~pos("NUM") > 0 | upper~pos("DEC") > 0 then return "DECIMAL"
  if upper = "DATE" then return "DATE"
  if upper = "DATETIME" then return "DATETIME"
  if upper~pos("BLOB") > 0 then return "BLOB"
  return "TEXT"

/* dev23: CHAR(4), VARCHAR(6) and DECIMAL(7,2) keep their numbers in a SQLite file; COLLATE RTRIM says that the blanks at the end do not count */
::method declared private
  use strict arg nativeColumn, col
  text = nativeColumn~declaredType~upper~space(0); parse var text type "(" inner ")" rest
  if inner == "" | rest \== "" then return
  parse var inner n "," s
  if \datatype(n, "W") then return
  if n < 1 then return
  select
    when type == "DECIMAL" then do; if s == "" then s = 0; if \datatype(s, "W") then return; if s < 0 | s > n then return; col["precision"] = n; col["scale"] = s; end
    when s \== "" then return
    when type == "CHAR" | type == "VARCHAR" then do; col["length"] = n; if nativeColumn~collation == "RTRIM" then if type == "CHAR" then col["fixed"] = .true; else col["padded"] = .true; end
    otherwise nop
  end

::method discover private
  native = self~nativeDatabase
  do nativeTable over native~schema
    raw = .table~new
    raw["name"] = nativeTable~name
    raw["columns"] = .array~new
    raw["generation"] = 0
    -- Avoid a full scan at every immutable-snapshot refresh. Row counts are
    -- evaluated only when explicitly requested, never during schema discovery.
    raw["rowCount"] = .nil
    do nativeColumn over nativeTable~columns
      col = .table~new
      col["name"] = nativeColumn~name
      col["type"] = self~sqliteType(nativeColumn~declaredType)
      col["nullable"] = \nativeColumn~notNull
      col["primaryKey"] = nativeColumn~primaryKey
      self~declared(nativeColumn, col); if nativeColumn~default \== .nil then col["default"] = nativeColumn~default~encodeBase64
      raw["columns"]~append(col)
    end
    self~tables[nativeTable~name] = .SQLiteDatabaseTable~new(native, nativeTable, raw)
  end
  return self~tables~items

::method table
  use arg name
  direct = self~tables[name]
  if direct \== .nil then return direct
  do key over self~tables~allIndexes
    if key~caselessEquals(name) then return self~tables[key]
  end
  return .nil

::method tableNames
  names = .array~new
  do name over self~tables~allIndexes
    names~append(name)
  end
  return names

::method tableRowCount
  use arg name
  t = self~table(name)
  if t == .nil then return .nil
  return t~rowCount

::method queryPatternLog
  return self~queryLog

::method currentIndexCandidateCount
  return .nil

::method joinMapSnapshot
  return .nil

::method selectAll
  use arg tableName
  return self~selectWhere(tableName, .nil)

::method selectWhere
  use arg tableName, predicate
  rs = .DatabaseResult~new(.DatabaseOperationType~SELECT)
  t = self~table(tableName)
  if t == .nil then return rs~fail(.Error~NOTFOUND, "SQLite table not found:" tableName)
  signal on syntax name sqliteReadError
  -- NoSQLServer still parses SQL, resolves predicates and validates returned
  -- candidates. SQLite's integer-primary-key rowid B-tree is traversed by our
  -- native ooRexx reader; no application SQL is passed to another evaluator.
  if predicate \== .nil then do
    if predicate~isA(.SQLComparisonPredicate) then do
      if predicate~operator = "=" then do
        keyColumn = t~definition~canonicalColumn(predicate~column)
        if keyColumn \== .nil then do
          keyIsRowid = .false
          do c over t~nativeTable~columns
            if c~name~caselessEquals(keyColumn) & c~rowidAlias then keyIsRowid = .true
          end
          wanted = predicate~value
          if keyIsRowid & .NoSQLIntegerSupport~isInteger(wanted) then do
            numeric digits 50
            keyValue = wanted~string
            if keyValue >= -(2 ** 63) & keyValue <= (2 ** 63 - 1) then do
              candidate = t~readRowByRowid(keyValue)
              found = .array~new
              if candidate \== .nil then do
                if predicate~evaluate(candidate, t~definition) == .true then found~append(candidate)
              end
              rs~rows = found
              rs~affectedRows = found~items
              rs~rowsScanned = found~items
              rs~accessPath = "SQLITE_NATIVE_ROWID_SEEK"
              signal off syntax
              return rs
            end
          end
        end
      end
    end
    -- A registered function may have an index of its own: SQLFunctionRegistry~rowids.
    if self~providerIndexUsable then do
      wantedRowids = .SQLFunctionRegistry~rowids(self, t, predicate)
      if wantedRowids \== .nil then do
        t = self~table(tableName)      -- a provider that asks for the generation can refresh the snapshot
        planned = self~rowidPlan(t, predicate)
        if planned == .nil then planned = .array~of(wantedRowids, "SQLITE_NATIVE_PROVIDER_ROWIDS")
        else if planned[1]~items >= wantedRowids~items then planned = .array~of(wantedRowids, "SQLITE_NATIVE_PROVIDER_ROWIDS")
      end
      else do
        t = self~table(tableName)
        planned = self~rowidPlan(t, predicate)
      end
    end
    else planned = self~rowidPlan(t, predicate)
    if planned \== .nil then do
      found = .array~new
      candidates = t~readRowsByRowids(self~inScanOrder(planned[1]))
      do candidate over candidates
        if predicate~evaluate(candidate, t~definition) == .true then found~append(candidate)
      end
      signal off syntax
      rs~rows = found
      rs~affectedRows = found~items
      rs~rowsScanned = candidates~items
      rs~accessPath = planned[2]
      return rs
    end
  end
  allRows = t~readRows
  signal off syntax
  found = .array~new
  do row over allRows
    if predicate == .nil then found~append(row)
    else if predicate~evaluate(row, t~definition) == .true then found~append(row)
  end
  rs~rows = found
  rs~affectedRows = found~items
  rs~rowsScanned = allRows~items
  rs~accessPath = "SQLITE_NATIVE_SCAN"
  return rs
sqliteReadError:
  conditionObject = condition("O"); signal off syntax
  messageText = conditionObject["MESSAGE"]
  if messageText == .nil | messageText = "" then messageText = conditionObject["ADDITIONAL"]
  if messageText == .nil then messageText = "Native SQLite read failed"
  return rs~fail(.Error~STORAGEERROR, messageText~string)

::method execute
  use arg sqlText
  return .NoSQLServerSQL~new(self, self~noSQLAlchemySealer, self~noSQLAlchemyAuthority)~execute(sqlText)

::method query
  use arg sqlText
  return self~execute(sqlText)

::method databaseCore
  return .NoSQLDatabaseCoreAdapter~new(self)

::method tableMetadata
  use arg tableName
  t = self~table(tableName)
  if t == .nil then return .nil
  return .DatabaseTableMetadata~new(t~definition)

::method queryTable
  use arg tableName
  queryResult = self~selectAll(tableName)
  if queryResult~status = .Error~SUCCESS then queryResult~metadata = self~tableMetadata(tableName)
  return queryResult

::method readCatalog
  raw = .table~new
  raw["name"] = self~path
  raw["formatVersion"] = 1
  raw["tables"] = self~tableNames
  return raw

::method version
  v = .NoSQLServerVersionInfo~new
  v~engine = "SQLITE"
  v~storage = "SQLITE_NATIVE_READONLY"
  v~features = .array~of("SQLITE_NATIVE_BINARY_READ","SQLITE_NATIVE_RELATION_PROVIDER","DATABASE_CORE_V034_RELATIONAL_SOURCE")
  return v

::method eventLog
  return .array~new

::method transactionManager
  return .nil


::class GeoPackageGeometry public
::attribute hex
::attribute geometryType
::attribute srid

::method init
  use arg hex, geometryType = "", srid = 0
  self~hex = hex~string~translate
  self~geometryType = geometryType
  self~srid = srid

::method string
  type = self~geometryType
  if type = "" then type = "GEOMETRY"
  return type || "(SRID=" || self~srid || ",GPKG_BLOB=" || self~hex~left(24) || "...)"

/*
 * v0.76 spatial kernel.
 *
 * Deliberately narrow and exact: decode GeoPackage binary containing 2D WKB
 * POINT or POLYGON.  ST_WITHIN is implemented for POINT within POLYGON;
 * ST_INTERSECTS supports POINT/POINT and POINT/POLYGON in either order.
 * Unsupported geometry kinds fail explicitly instead of being approximated.
 */
::class NoSQLSpatialSupport public

::method geometryObject class private
  use arg value
  if value == .nil then return .nil
  if value~isA(.GeoPackageGeometry) then return value
  if value~isA(.DatabaseGeometryValue) then do
    inner = value~value
    if inner \== .nil then do
      if inner~isA(.GeoPackageGeometry) then return inner
    end
    if value~encoding = .DatabaseSpatialEncoding~GPKGBLOBHEX then ,
      return .GeoPackageGeometry~new(value~rawValue, value~geometryType, value~srid)
  end
  raise syntax 93.900 additional("Spatial function requires a typed GeoPackage geometry value")

::method parse class
  numeric digits 40
  use arg value
  geometry = self~geometryObject(value)
  if geometry == .nil then return .nil
  hex = geometry~hex~string~translate
  if hex~length // 2 \= 0 then raise syntax 93.900 additional("Invalid GeoPackage geometry hex length")
  bytes = x2c(hex)
  if bytes~length < 13 then raise syntax 93.900 additional("Truncated GeoPackage geometry")
  if bytes~substr(1, 2) \= "GP" then raise syntax 93.900 additional("GeoPackage geometry magic is missing")
  flags = c2d(bytes~substr(4, 1))
  little = flags // 2
  envelopeCode = (flags % 2) // 8
  emptyFlag = (flags % 16) // 2
  if emptyFlag = 1 then raise syntax 93.900 additional("Empty GeoPackage geometry is not supported by spatial predicates")
  envelopeBytes = 0
  select
    when envelopeCode = 0 then envelopeBytes = 0
    when envelopeCode = 1 then envelopeBytes = 32
    when envelopeCode = 2 | envelopeCode = 3 then envelopeBytes = 48
    when envelopeCode = 4 then envelopeBytes = 64
    otherwise raise syntax 93.900 additional("Invalid GeoPackage envelope code")
  end
  blobSrid = self~uint32(bytes, 5, little)
  wkbOffset = 9 + envelopeBytes
  if wkbOffset + 4 > bytes~length then raise syntax 93.900 additional("Truncated GeoPackage WKB")
  parsed = self~parseWkb(bytes, wkbOffset)
  declaredSrid = geometry~srid
  if declaredSrid \= 0 & blobSrid \= 0 & declaredSrid \= blobSrid then ,
    raise syntax 93.900 additional("GeoPackage geometry metadata/blob SRID mismatch:" declaredSrid "vs" blobSrid)
  if declaredSrid \= 0 then parsed["srid"] = declaredSrid
  else parsed["srid"] = blobSrid
  parsed["declaredType"] = geometry~geometryType~string~translate
  if parsed["declaredType"] \= "" & parsed["declaredType"] \= parsed["type"] then ,
    raise syntax 93.900 additional("GeoPackage geometry metadata/WKB type mismatch")
  return parsed

::method parseWkb class private
  numeric digits 40
  use arg bytes, offset
  byteOrder = c2d(bytes~substr(offset, 1))
  if byteOrder \= 0 & byteOrder \= 1 then raise syntax 93.900 additional("Invalid WKB byte order")
  little = byteOrder = 1
  typeCode = self~uint32(bytes, offset + 1, little)
  if typeCode = 1 then do
    if offset + 20 > bytes~length then raise syntax 93.900 additional("Truncated WKB POINT")
    out = .directory~new
    out["type"] = "POINT"
    out["x"] = self~float64(bytes, offset + 5, little)
    out["y"] = self~float64(bytes, offset + 13, little)
    return out
  end
  if typeCode = 3 then do
    ringCount = self~uint32(bytes, offset + 5, little)
    pos = offset + 9
    rings = .array~new
    do r = 1 to ringCount
      if pos + 3 > bytes~length then raise syntax 93.900 additional("Truncated WKB POLYGON ring count")
      pointCount = self~uint32(bytes, pos, little)
      pos += 4
      ring = .array~new
      do i = 1 to pointCount
        if pos + 15 > bytes~length then raise syntax 93.900 additional("Truncated WKB POLYGON coordinate")
        point = .directory~new
        point["x"] = self~float64(bytes, pos, little)
        point["y"] = self~float64(bytes, pos + 8, little)
        ring~append(point)
        pos += 16
      end
      if ring~items < 4 then raise syntax 93.900 additional("WKB POLYGON ring requires at least four positions")
      rings~append(ring)
    end
    if rings~items = 0 then raise syntax 93.900 additional("Empty WKB POLYGON is not supported")
    out = .directory~new
    out["type"] = "POLYGON"
    out["rings"] = rings
    return out
  end
  raise syntax 93.900 additional("Spatial WKB geometry type is not supported:" typeCode)

::method uint32 class private
  numeric digits 40
  use arg bytes, offset, little
  raw = bytes~substr(offset, 4)
  if raw~length \= 4 then raise syntax 93.900 additional("Truncated WKB uint32")
  if little then raw = self~reverseBytes(raw)
  return c2d(raw)

::method float64 class private
  numeric digits 40
  use arg bytes, offset, little
  raw = bytes~substr(offset, 8)
  if raw~length \= 8 then raise syntax 93.900 additional("Truncated WKB float64")
  if little then raw = self~reverseBytes(raw)
  bits = c2d(raw)
  sign = 1
  if bits >= 2 ** 63 then do
    sign = -1
    bits -= 2 ** 63
  end
  exponent = bits % (2 ** 52)
  fraction = bits // (2 ** 52)
  if exponent = 2047 then raise syntax 93.900 additional("WKB NaN/Infinity coordinate is not supported")
  if exponent = 0 then do
    if fraction = 0 then return 0 * sign
    value = (fraction / (2 ** 52)) * (2 ** -1022)
  end
  else value = (1 + fraction / (2 ** 52)) * (2 ** (exponent - 1023))
  return sign * value

::method reverseBytes class private
  use arg bytes
  out = ""
  do i = bytes~length to 1 by -1
    out ||= bytes~substr(i, 1)
  end
  return out

::method srid class
  use arg value
  parsed = self~parse(value)
  if parsed == .nil then return .nil
  return parsed["srid"]

::method geometryType class
  use arg value
  parsed = self~parse(value)
  if parsed == .nil then return .nil
  return parsed["type"]

::method x class
  use arg value
  parsed = self~parse(value)
  if parsed["type"] \= "POINT" then raise syntax 93.900 additional("ST_X requires POINT geometry")
  return parsed["x"]

::method y class
  use arg value
  parsed = self~parse(value)
  if parsed["type"] \= "POINT" then raise syntax 93.900 additional("ST_Y requires POINT geometry")
  return parsed["y"]

::method ensureSameSrid class private
  use arg left, right
  ls = left["srid"]
  rs = right["srid"]
  if ls \= 0 & rs \= 0 & ls \= rs then raise syntax 93.900 additional("Spatial predicate SRID mismatch:" ls "vs" rs)

::method within class
  use arg leftValue, rightValue
  left = self~parse(leftValue)
  right = self~parse(rightValue)
  self~ensureSameSrid(left, right)
  if left["type"] \= "POINT" | right["type"] \= "POLYGON" then ,
    raise syntax 93.900 additional("ST_WITHIN v0.76 supports POINT within POLYGON only")
  location = self~pointInPolygon(left["x"], left["y"], right["rings"])
  return location = "INSIDE"

::method intersects class
  use arg leftValue, rightValue
  left = self~parse(leftValue)
  right = self~parse(rightValue)
  self~ensureSameSrid(left, right)
  if left["type"] = "POINT" & right["type"] = "POINT" then ,
    return left["x"] = right["x"] & left["y"] = right["y"]
  if left["type"] = "POINT" & right["type"] = "POLYGON" then ,
    return self~pointInPolygon(left["x"], left["y"], right["rings"]) \= "OUTSIDE"
  if left["type"] = "POLYGON" & right["type"] = "POINT" then ,
    return self~pointInPolygon(right["x"], right["y"], left["rings"]) \= "OUTSIDE"
  raise syntax 93.900 additional("ST_INTERSECTS v0.76 supports POINT/POINT and POINT/POLYGON only")

::method pointInPolygon class private
  numeric digits 40
  use arg x, y, rings
  outer = self~pointInRing(x, y, rings[1])
  if outer = "BOUNDARY" then return "BOUNDARY"
  if outer = "OUTSIDE" then return "OUTSIDE"
  do r = 2 to rings~items
    hole = self~pointInRing(x, y, rings[r])
    if hole = "BOUNDARY" then return "BOUNDARY"
    if hole = "INSIDE" then return "OUTSIDE"
  end
  return "INSIDE"

::method pointInRing class private
  numeric digits 40
  use arg x, y, ring
  inside = .false
  do i = 1 to ring~items - 1
    a = ring[i]
    b = ring[i + 1]
    x1 = a["x"]; y1 = a["y"]
    x2 = b["x"]; y2 = b["y"]
    if self~pointOnSegment(x, y, x1, y1, x2, y2) then return "BOUNDARY"
    crosses = ((y1 > y) & (y2 <= y)) | ((y2 > y) & (y1 <= y))
    if crosses then do
      crossingX = x1 + ((y - y1) * (x2 - x1) / (y2 - y1))
      if crossingX > x then inside = \inside
    end
  end
  if inside then return "INSIDE"
  return "OUTSIDE"

::method pointOnSegment class private
  numeric digits 40
  use arg x, y, x1, y1, x2, y2
  cross = (x - x1) * (y2 - y1) - (y - y1) * (x2 - x1)
  epsilon = 0.000000001
  if abs(cross) > epsilon then return .false
  if x < min(x1, x2) - epsilon | x > max(x1, x2) + epsilon then return .false
  if y < min(y1, y2) - epsilon | y > max(y1, y2) + epsilon then return .false
  return .true

::class GeoPackageDatabaseTable public
::attribute path
::attribute bridge
::attribute definition
::attribute geometryColumn
::attribute geometryType
::attribute srid
::attribute generation
::attribute nativeDatabase

::method init
  use arg path, bridge, rawDefinition, geometryColumn = "", geometryType = "", srid = 0, nativeDatabase = .nil
  self~path = path
  -- Kept only as a compatibility attribute for callers that inspect it.
  -- v0.74 never executes this value and never shells to a SQLite helper.
  self~bridge = bridge
  self~definition = .TableDefinition~new(rawDefinition)
  self~geometryColumn = geometryColumn
  self~geometryType = geometryType
  self~srid = srid
  self~generation = 0
  if nativeDatabase == .nil then nativeDatabase = .SQLiteNativeDatabase~new(path)
  self~nativeDatabase = nativeDatabase

::method readRows
  nativeRows = self~nativeDatabase~rows(self~definition~name)
  rows = .array~new
  do nativeRow over nativeRows
    values = .table~new
    do name over nativeRow~allIndexes
      value = nativeRow[name]
      if name~caselessEquals(self~geometryColumn) & value \== .nil then do
        if value~isA(.SQLiteNativeBlob) then value = .GeoPackageGeometry~new(value~hex, self~geometryType, self~srid)
      end
      values[name] = value
    end
    rows~append(.DatabaseRow~new(values))
  end
  return rows

::method rowCount
  return self~definition~rowCount

::class NullQueryPatternLog public
::method record
  return 0

::class GeoPackageDatabaseEngine subclass NoSQLAlchemyObject public
::attribute path
::attribute bridge
::attribute tables
::attribute queryLog
::attribute nativeDatabase

::method init
  use arg path, bridge = "", alchemySealer = .nil, alchemyAuthority = .nil
  self~init:super("GEOPACKAGE_ENGINE", alchemySealer, alchemyAuthority)
  self~registerNoSQLMethod("EXECUTE", "execute read-only SQL against GeoPackage relations", "READ")
  self~registerNoSQLMethod("QUERY", "query GeoPackage relations", "READ")
  self~path = path
  -- The bridge argument remains accepted for source compatibility with v0.67+
  -- callers, but v0.74 is native ooRexx and does not invoke it.
  self~bridge = bridge
  self~tables = .table~new
  self~queryLog = .NullQueryPatternLog~new
  self~nativeDatabase = .SQLiteNativeDatabase~new(path)
  self~discover

::method sqliteType private
  use arg declaredType, isGeometry = .false
  if isGeometry then return "GEOMETRY"
  upper = declaredType~translate
  if upper~pos("INT") > 0 then return "INTEGER"
  if upper~pos("REAL") > 0 | upper~pos("FLOA") > 0 | upper~pos("DOUB") > 0 | upper~pos("NUM") > 0 | upper~pos("DEC") > 0 then return "DECIMAL"
  if upper = "DATE" then return "DATE"
  if upper = "DATETIME" then return "DATETIME"
  if upper~pos("BLOB") > 0 then return "BLOB"
  return "TEXT"

::method discover private
  native = self~nativeDatabase
  contentsTable = native~table("gpkg_contents")
  geometryTable = native~table("gpkg_geometry_columns")
  if contentsTable == .nil then raise syntax 93.900 additional("GeoPackage gpkg_contents table not found")

  geometryColumns = .table~new
  geometryTypes = .table~new
  geometrySrids = .table~new
  if geometryTable \== .nil then do
    do row over native~rows("gpkg_geometry_columns")
      tableName = row["table_name"]
      if tableName == .nil then iterate
      geometryColumns[tableName] = row["column_name"]
      geometryTypes[tableName] = row["geometry_type_name"]
      geometrySrids[tableName] = row["srs_id"]
    end
  end

  do content over native~rows("gpkg_contents")
    tableName = content["table_name"]
    if tableName == .nil then iterate
    nativeTable = native~table(tableName)
    if nativeTable == .nil then iterate
    if nativeTable~withoutRowid then raise syntax 93.900 additional("GeoPackage table uses unsupported WITHOUT ROWID storage:" tableName)

    geometryColumn = geometryColumns[tableName]
    if geometryColumn == .nil then geometryColumn = ""
    geometryType = geometryTypes[tableName]
    if geometryType == .nil then geometryType = ""
    srid = geometrySrids[tableName]
    if srid == .nil then srid = content["srs_id"]
    if srid == .nil then srid = 0

    raw = .table~new
    raw["name"] = tableName
    raw["columns"] = .array~new
    raw["generation"] = 0
    raw["rowCount"] = native~rowCount(tableName)

    do nativeColumn over nativeTable~columns
      col = .table~new
      col["name"] = nativeColumn~name
      isGeometry = nativeColumn~name~caselessEquals(geometryColumn)
      col["type"] = self~sqliteType(nativeColumn~declaredType, isGeometry)
      col["nullable"] = \nativeColumn~notNull
      col["primaryKey"] = nativeColumn~primaryKey
      raw["columns"]~append(col)
    end

    self~tables[tableName] = .GeoPackageDatabaseTable~new(self~path, self~bridge, raw, geometryColumn, geometryType, srid, native)
  end
  return self~tables~items

::method table
  use arg name
  direct = self~tables[name]
  if direct \== .nil then return direct
  do key over self~tables~allIndexes
    if key~caselessEquals(name) then return self~tables[key]
  end
  return .nil

::method tableNames
  names = .array~new
  do name over self~tables~allIndexes
    names~append(name)
  end
  return names

::method tableRowCount
  use arg name
  t = self~table(name)
  if t == .nil then return .nil
  return t~rowCount

::method queryPatternLog
  return self~queryLog

::method currentIndexCandidateCount
  return .nil

::method joinMapSnapshot
  return .nil

::method selectAll
  use arg tableName
  return self~selectWhere(tableName, .nil)

::method selectWhere
  use arg tableName, predicate
  rs = .DatabaseResult~new(.DatabaseOperationType~SELECT)
  t = self~table(tableName)
  if t == .nil then return rs~fail(.Error~NOTFOUND, "GeoPackage table not found:" tableName)
  signal on syntax name nativeReadError
  allRows = t~readRows
  signal off syntax
  found = .array~new
  do row over allRows
    if predicate == .nil then found~append(row)
    else if predicate~evaluate(row, t~definition) == .true then found~append(row)
  end
  rs~rows = found
  rs~affectedRows = found~items
  rs~rowsScanned = allRows~items
  rs~accessPath = "GEOPACKAGE_NATIVE_SQLITE_SCAN"
  return rs
nativeReadError:
  conditionObject = condition("O"); signal off syntax
  messageText = conditionObject["MESSAGE"]
  if messageText == .nil | messageText = "" then messageText = conditionObject["ADDITIONAL"]
  if messageText == .nil then messageText = "Native SQLite/GeoPackage read failed"
  return rs~fail(.Error~STORAGEERROR, messageText~string)

::method execute
  use arg sqlText
  return .NoSQLServerSQL~new(self, self~noSQLAlchemySealer, self~noSQLAlchemyAuthority)~execute(sqlText)

::method query
  use arg sqlText
  return self~execute(sqlText)

::method databaseCore
  return .NoSQLDatabaseCoreAdapter~new(self)

::method tableMetadata
  use arg tableName
  t = self~table(tableName)
  if t == .nil then return .nil
  return .DatabaseTableMetadata~new(t~definition, t~geometryColumn, t~geometryType, t~srid)

::method queryTable
  use arg tableName
  queryResult = self~selectAll(tableName)
  if queryResult~status = .Error~SUCCESS then queryResult~metadata = self~tableMetadata(tableName)
  return queryResult

::method readCatalog
  raw = .table~new
  raw["name"] = self~path
  raw["formatVersion"] = 1
  raw["tables"] = self~tableNames
  return raw

::method version
  v = .NoSQLServerVersionInfo~new
  v~engine = "GEOPACKAGE"
  v~storage = "SQLITE_GPKG_NATIVE_READONLY"
  v~features = .array~of("GEOPACKAGE_READ","GEOPACKAGE_SCHEMA_DISCOVERY","SQLITE_NATIVE_BINARY_READ","GEOMETRY_TYPED_VALUE","SPATIAL_POINT_POLYGON_FUNCTIONS","ST_WITHIN_POINT_POLYGON","ST_INTERSECTS_POINT_POLYGON","ST_GEOMETRY_ACCESSORS","DATABASE_CORE_V034_GEOMETRY","DATABASE_CORE_V034_RELATIONAL_SOURCE")
  return v

::method eventLog
  return .array~new

::method transactionManager
  return .nil

::class FederatedDatabaseEngine subclass NoSQLAlchemyObject public
::attribute fileEngine
::attribute objectEngine
::attribute externalEngines

::method init
  use arg fileRoot, alchemySealer = .nil, alchemyAuthority = .nil
  self~init:super("FEDERATED_ENGINE", alchemySealer, alchemyAuthority)
  self~registerNoSQLMethod("ADDENGINE", "attach an external relation provider", "MUTATE")
  self~registerNoSQLMethod("EXECUTE", "execute SQL across federated relation providers", "UNKNOWN")
  self~registerNoSQLMethod("QUERY", "query federated relations", "READ")
  self~fileEngine=.FileDatabaseEngine~new(fileRoot, .nil, alchemySealer, alchemyAuthority)
  self~objectEngine=.ObjectDatabaseEngine~new(alchemySealer, alchemyAuthority)
  self~externalEngines=.array~new

::method addEngine
  use arg engine
  self~externalEngines~append(engine)
  return engine

::method register
  use arg name,collection,mapping
  return self~objectEngine~register(name,collection,mapping)

::method registerSnapshot
  use arg name,collection,mapping
  return self~objectEngine~registerSnapshot(name,collection,mapping)

::method snapshotTable
  use arg sourceName,snapshotName
  return self~objectEngine~snapshotTable(sourceName,snapshotName)

/*
 * Federated engine facade parity.  Consumers above the database layer should
 * not need to know whether a table is FILE, OBJECT/SNAPSHOT, GeoPackage, or
 * another registered external provider.
 */
::method execute
  use arg sqlText
  return .NoSQLServerSQL~new(self, self~noSQLAlchemySealer, self~noSQLAlchemyAuthority)~execute(sqlText)

::method query
  use arg sqlText
  return self~execute(sqlText)

::method databaseCore
  return .NoSQLDatabaseCoreAdapter~new(self)

::method tableMetadata
  use arg tableName
  t = self~objectEngine~table(tableName)
  if t \== .nil then return self~metadataForTable(t)
  t = self~fileEngine~table(tableName)
  if t \== .nil then return self~metadataForTable(t)
  do engine over self~externalEngines
    t = engine~table(tableName)
    if t \== .nil then return self~metadataForTable(t)
  end
  return .nil

/*
 * Build metadata from the relation object rather than calling back into an
 * external engine package.  Older external adapters were written for the
 * v0.68 contract where federation owned DatabaseTableMetadata construction;
 * making the adapter instantiate NoSQLServer classes leaks package identity
 * across the provider boundary and can fail even when its relation definition
 * is otherwise perfectly usable.
 *
 * Geometry is capability-shaped: a relation that exposes geometryColumn,
 * geometryType and srid contributes those facts.  Ordinary FILE, OBJECT,
 * SNAPSHOT and Algorithm Relation tables need no provider-specific branch.
 */
::method metadataForTable private
  use arg t
  geometryColumn = ""
  geometryType = ""
  srid = 0
  if t~hasMethod("geometryColumn") then geometryColumn = t~geometryColumn
  if t~hasMethod("geometryType") then geometryType = t~geometryType
  if t~hasMethod("srid") then srid = t~srid
  return .DatabaseTableMetadata~new(t~definition, geometryColumn, geometryType, srid)

::method queryTable
  use arg tableName
  queryResult = self~selectAll(tableName)
  if queryResult~status = .Error~SUCCESS then queryResult~metadata = self~tableMetadata(tableName)
  return queryResult

::method appendCatalogName private
  use arg names, seen, tableName
  if tableName == .nil then return .false
  key = tableName~string~translate
  if seen~hasIndex(key) then return .false
  names~append(tableName~string)
  seen[key] = .true
  return .true

::method readCatalog
  raw = self~fileEngine~readCatalog
  merged = raw~copy
  names = .array~new
  seen = .table~new

  existing = raw["tables"]
  if existing \== .nil then do tableName over existing
    ignore = self~appendCatalogName(names, seen, tableName)
  end

  do key over self~objectEngine~tables~allIndexes
    objectTable = self~objectEngine~tables[key]
    if objectTable == .nil then iterate
    ignore = self~appendCatalogName(names, seen, objectTable~definition~name)
  end

  do external over self~externalEngines
    if external~hasMethod("readCatalog") then do
      externalCatalog = external~readCatalog
      externalNames = externalCatalog["tables"]
      if externalNames \== .nil then do externalName over externalNames
        ignore = self~appendCatalogName(names, seen, externalName)
      end
    end
    else if external~hasMethod("tableNames") then do
      externalNames = external~tableNames
      do externalName over externalNames
        ignore = self~appendCatalogName(names, seen, externalName)
      end
    end
  end

  names~sort
  merged["tables"] = names
  return merged

::method table
  use arg name
  t=self~objectEngine~table(name)
  if t \== .nil then return t
  t=self~fileEngine~table(name)
  if t \== .nil then return t
  do engine over self~externalEngines
    t=engine~table(name)
    if t \== .nil then return t
  end
  return .nil

::method engineForTable private
  use arg name
  if self~objectEngine~table(name) \== .nil then return self~objectEngine
  if self~fileEngine~table(name) \== .nil then return self~fileEngine
  do engine over self~externalEngines
    if engine~table(name) \== .nil then return engine
  end
  return .nil

::method version
  v=self~fileEngine~version
  v~engine="FEDERATED"
  if self~externalEngines~items > 0 then v~storage="FILE+LIVE_OBJECTS+EXTERNAL"
  else v~storage="FILE+LIVE_OBJECTS"
  filtered=.array~new
  do feature over v~features
    upper=feature~translate
    if upper~startsWith("TRANSACTION") then iterate
    if upper="SAVEPOINTS" then iterate
    if upper~startsWith("PREPARED_") then iterate
    filtered~append(feature)
  end
  v~features=filtered
  return v

::method transaction
  return .ObjectUnsupportedTransaction~new

::method events
  return self~objectEngine~events

::method mutationGraph
  return .nil

::method queryPatternLog
  return self~fileEngine~queryPatternLog

::method tableRowCount
  use arg tableName
  t=self~table(tableName)
  if t==.nil then return .nil
  return t~rowCount

::method currentIndexCandidateCount
  use arg tableName,column,wanted
  owner = self~engineForTable(tableName)
  if owner == .nil then return .nil
  if \owner~hasMethod("currentIndexCandidateCount") then return .nil
  return owner~currentIndexCandidateCount(tableName,column,wanted)

::method joinMapSnapshot
  return .nil

::method selectAll
  use arg tableName
  return self~selectWhere(tableName,.nil)

::method selectWhere
  use arg tableName,predicate
  owner = self~engineForTable(tableName)
  if owner == .nil then do
    rs=.DatabaseResult~new(.DatabaseOperationType~SELECT)
    return rs~fail(.Error~NOTFOUND,"Table not found:" tableName)
  end
  if \owner~hasMethod("selectWhere") then do
    rs=.DatabaseResult~new(.DatabaseOperationType~SELECT)
    return rs~fail(.Error~SQLUNSUPPORTED,"Table provider does not support SELECT:" tableName)
  end
  return owner~selectWhere(tableName,predicate)

::method selectJoin
  use arg leftName,leftColumn,rightName,rightColumn
  rs=.DatabaseResult~new(.DatabaseOperationType~SELECT)
  left=self~table(leftName); right=self~table(rightName)
  if left==.nil then return rs~fail(.Error~NOTFOUND,"Table not found:" leftName)
  if right==.nil then return rs~fail(.Error~NOTFOUND,"Table not found:" rightName)
  lc=left~definition~canonicalColumn(leftColumn); rc=right~definition~canonicalColumn(rightColumn)
  if lc==.nil | rc==.nil then return rs~fail(.Error~SCHEMAERROR,"Unknown join column")
  leftRows=left~readRows; rightRows=right~readRows
  buckets=.table~new
  do rrow over rightRows
    v=rrow[rc]
    if v==.nil then iterate
    arr=buckets[v~string]
    if arr==.nil then arr=.array~new
    arr~append(rrow); buckets[v~string]=arr
  end
  out=.array~new
  do lrow over leftRows
    v=lrow[lc]
    if v==.nil then iterate
    matches=buckets[v~string]
    if matches==.nil then iterate
    do rrow over matches
      out~append(self~qualifiedJoinRow(left,lrow,right,rrow))
    end
  end
  rs~rows=out; rs~affectedRows=out~items; rs~rowsScanned=leftRows~items+rightRows~items
  rs~accessPath="FEDERATED_TABLE_SCAN"
  return rs

::method selectJoinWithSidePredicate
  use arg leftName,leftColumn,rightName,rightColumn,side,predicate
  rs=self~selectJoin(leftName,leftColumn,rightName,rightColumn)
  if rs~status \= .Error~SUCCESS then return rs
  -- correctness-first: SQL executor may still apply its own WHERE later.
  return rs

::method selectCrossJoin
  use arg leftName,rightName
  rs=.DatabaseResult~new(.DatabaseOperationType~SELECT)
  left=self~table(leftName); right=self~table(rightName)
  if left==.nil | right==.nil then return rs~fail(.Error~NOTFOUND,"Cross join table not found")
  out=.array~new; leftRows=left~readRows; rightRows=right~readRows
  do lrow over leftRows
    do rrow over rightRows
      out~append(self~qualifiedJoinRow(left,lrow,right,rrow))
    end
  end
  rs~rows=out; rs~affectedRows=out~items; rs~rowsScanned=leftRows~items+rightRows~items; rs~accessPath="FEDERATED_CROSS_SCAN"
  return rs

::method selectCrossJoinWithSidePredicate
  use arg leftName,rightName,side,predicate
  return self~selectCrossJoin(leftName,rightName)

::method qualifiedJoinRow private
  use arg left,lrow,right,rrow
  values=.table~new
  do col over left~definition~columns
    values[left~definition~name || "." || col~name]=lrow[col~name]
  end
  do col over right~definition~columns
    values[right~definition~name || "." || col~name]=rrow[col~name]
  end
  return .DatabaseRow~new(values)

::method insert
  use arg tableName,values
  return self~dispatchTableMutation(tableName, "INSERT", "insert", .array~of(tableName, values))
::method insertMany
  use arg tableName,values
  return self~dispatchTableMutation(tableName, "INSERT", "insertMany", .array~of(tableName, values))
::method updateWhere
  use arg tableName,predicate,assignments
  return self~dispatchTableMutation(tableName, "UPDATE", "updateWhere", .array~of(tableName, predicate, assignments))
::method deleteWhere
  use arg tableName,predicate
  return self~dispatchTableMutation(tableName, "DELETE", "deleteWhere", .array~of(tableName, predicate))

/*
 * Resolve mutations by relation ownership, not by assuming that every
 * non-object table belongs to the FILE engine.  This keeps read-only external
 * relations honest (SQLUNSUPPORTED rather than a misleading FILE NOTFOUND)
 * while allowing a future writable external provider to implement the normal
 * mutation messages without adding a provider-specific branch here.
 */
::method dispatchTableMutation private
  use arg tableName, operation, messageName, arguments
  owner = self~engineForTable(tableName)
  rs = .DatabaseResult~new(operation)
  if owner == .nil then return rs~fail(.Error~NOTFOUND, "Table not found:" tableName)
  if \owner~hasMethod(messageName) then return rs~fail(.Error~SQLUNSUPPORTED, "Table provider does not support " || operation || ":" tableName)
  return owner~sendWith(messageName, arguments)
::method createTable
  forward to (self~fileEngine)
::method dropTable
  forward to (self~fileEngine)

::class FileDatabaseEngine subclass NoSQLAlchemyObject public
::attribute root
::attribute queryLog
::attribute runtime
::attribute mutationGraph
::attribute instrumentation

::method init
  use arg root, mutationGraph = .nil, alchemySealer = .nil, alchemyAuthority = .nil
  self~init:super("FILE_ENGINE", alchemySealer, alchemyAuthority)
  self~registerNoSQLMethod("EXECUTE", "execute SQL against durable file relations", "UNKNOWN")
  self~registerNoSQLMethod("QUERY", "query durable file relations", "READ")
  self~registerNoSQLMethod("TRANSACTION", "create a staged database transaction", "MUTATE")
  self~mutationGraph = mutationGraph
  self~instrumentation = .nil
  recovered = .DatabaseFileSystem~recoverPublication(root)
  self~root = .DatabaseFileSystem~canonicalRoot(root)
  rt = .local["NOSQLSERVER.RUNTIME"]
  if rt == .nil then do
    rt = .NoSQLServerRuntime~new(alchemySealer, alchemyAuthority)
    .local["NOSQLSERVER.RUNTIME"] = rt
  end
  self~runtime = rt
  self~queryLog = rt~queryPatternLog(root)
  self~installForeignKeyRules

::method installForeignKeyRules private
  raw = self~readCatalog
  names = raw["tables"]
  if names == .nil then return .true
  do tableName over names
    ignore = self~installForeignKeyRulesForTable(tableName)
  end
  return .true

::method installForeignKeyRulesForTable private
  use arg tableName
  child = self~table(tableName)
  if child == .nil then return .false
  do fk over child~definition~foreignKeys
    rule = .DatabaseForeignKeyRule~new(self, fk, child~definition~name)
    base = "FK." || child~definition~name~translate || "." || fk~column~translate || "->" || fk~referencesTable~translate || "." || fk~referencesColumn~translate
    ignore = self~events~onUnique(base || ".CHILD.INSERT", .DatabaseEventType~BEFORE_INSERT, child~definition~name, rule)
    ignore = self~events~onUnique(base || ".CHILD.UPDATE", .DatabaseEventType~BEFORE_UPDATE, child~definition~name, rule)
    ignore = self~events~onUnique(base || ".PARENT.DELETE", .DatabaseEventType~BEFORE_DELETE, fk~referencesTable, rule)
    ignore = self~events~onUnique(base || ".PARENT.UPDATE", .DatabaseEventType~BEFORE_UPDATE, fk~referencesTable, rule)
    ignore = self~events~onUnique(base || ".PARENT.UPDATE.AFTER", .DatabaseEventType~AFTER_UPDATE, fk~referencesTable, rule)
  end
  return .true

::method validateForeignKeyDefinition private
  use arg childTableName, fk
  parent = self~table(fk~referencesTable)
  if parent == .nil then raise syntax 93.900 additional("FOREIGN KEY parent table not found:" fk~referencesTable)
  parentColumn = parent~definition~canonicalColumn(fk~referencesColumn)
  if parentColumn == .nil then raise syntax 93.900 additional("FOREIGN KEY parent column not found:" fk~referencesColumn)
  fk~referencesColumn = parentColumn

  parentIsKey = .false
  if parent~definition~primaryKey~items = 1 then do
    if parent~definition~primaryKey[1]~caselessEquals(parentColumn) then parentIsKey = .true
  end
  do uniqueKey over parent~definition~uniqueConstraints
    if uniqueKey~items = 1 then do
      if uniqueKey[1]~caselessEquals(parentColumn) then parentIsKey = .true
    end
  end
  if \parentIsKey then raise syntax 93.900 additional("FOREIGN KEY target must be PRIMARY KEY or UNIQUE:" fk~referencesTable || "." || parentColumn)

  child = self~table(childTableName)
  if child \== .nil then do
    childCol = child~definition~column(fk~column)
    parentCol = parent~definition~column(parentColumn)
    if childCol \== .nil then if childCol~type \= parentCol~type then raise syntax 93.900 additional("FOREIGN KEY column types must match")
  end

  if fk~onDelete \= "RESTRICT" & fk~onDelete \= "NO ACTION" & fk~onDelete \= "CASCADE" & fk~onDelete \= "SET NULL" then raise syntax 93.900 additional("Unsupported FOREIGN KEY ON DELETE action:" fk~onDelete)
  if fk~onUpdate \= "RESTRICT" & fk~onUpdate \= "NO ACTION" & fk~onUpdate \= "CASCADE" & fk~onUpdate \= "SET NULL" then raise syntax 93.900 additional("Unsupported FOREIGN KEY ON UPDATE action:" fk~onUpdate)
  return .true

::method version
  raw = self~readCatalog
  formatVersion = raw["formatVersion"]
  if formatVersion == .nil then formatVersion = 1
  return .NoSQLServerVersionInfo~new(formatVersion)

::method execute
  use arg sqlText
  return .NoSQLServerSQL~new(self, self~noSQLAlchemySealer, self~noSQLAlchemyAuthority)~execute(sqlText)

::method query
  use arg sqlText
  return self~execute(sqlText)

::method primaryKeyCache
  use arg tableName
  t = self~table(tableName)
  if t == .nil then return .nil
  return self~runtime~primaryKeyCache(self~root, t)

::method invalidatePrimaryKeyCache
  use arg tableName
  return self~runtime~invalidatePrimaryKeyCache(self~root, tableName)

::method stagedMutationGraph
  return .DatabaseMutationGraph~new(self)

::method requiresMutationGraph private
  use arg parentTable, operation
  raw = self~readCatalog
  names = raw["tables"]
  if names == .nil then return .false
  do childName over names
    child = self~table(childName)
    if child == .nil then iterate
    do fk over child~definition~foreignKeys
      if \fk~referencesTable~caselessEquals(parentTable) then iterate
      if operation~translate = "DELETE" then do
        if fk~onDelete = "CASCADE" | fk~onDelete = "SET NULL" then return .true
      end
      if operation~translate = "UPDATE" then do
        if fk~onUpdate = "CASCADE" | fk~onUpdate = "SET NULL" then return .true
      end
    end
  end
  return .false

::method transaction
  return .DatabaseTransaction~new(self, self~noSQLAlchemySealer, self~noSQLAlchemyAuthority)

::method databaseCore
  return .NoSQLDatabaseCoreAdapter~new(self, self~noSQLAlchemySealer, self~noSQLAlchemyAuthority)

::method tableMetadata
  use arg tableName
  t = self~table(tableName)
  if t == .nil then return .nil
  return .DatabaseTableMetadata~new(t~definition)

::method queryTable
  use arg tableName
  queryResult = self~selectAll(tableName)
  if queryResult~status = .Error~SUCCESS then queryResult~metadata = self~tableMetadata(tableName)
  return queryResult

::method databaseSignature
  return .DatabaseFileSystem~signature(self~root)

::method table
  use arg name
  path = self~root || "/tables/" || name
  if stream(path || "/table.yaml", "c", "query exists") = "" then return .nil
  return .FileDatabaseTable~new(path, self)

::method compactTable
  use arg name
  rs = .DatabaseResult~new(.DatabaseOperationType~MAINTENANCE)
  t = self~table(name)
  if t == .nil then return rs~fail(.Error~NOTFOUND, "Table not found:" name)
  signal on syntax name compactError
  rs~affectedRows = t~compactStorage
  signal off syntax
  rs~message = "COMPACTED"
  return rs
compactError:
  conditionObject = condition("O")
  signal off syntax
  messageText = conditionObject["MESSAGE"]
  if messageText == .nil | messageText = "" then messageText = conditionObject["ADDITIONAL"]
  if messageText == .nil then messageText = "Unable to compact table"
  return rs~fail(.Error~STORAGEERROR, messageText~string)

::method events
  if self~mutationGraph \== .nil then return self~mutationGraph~eventRegistry
  return self~runtime~eventRegistry(self~root)

::method readCatalog
  catalogPath = self~root || "/database.yaml"
  if stream(catalogPath, "c", "query exists") \= "" then return .Yaml~new~parseFile(catalogPath)
  raw = .table~new
  slash = self~root~lastPos("/")
  if slash = 0 then dbName = self~root
  else dbName = self~root~substr(slash + 1)
  if dbName = "" then dbName = "filedb"
  raw["name"] = dbName
  raw["formatVersion"] = 1
  raw["tables"] = .array~new
  return raw

::method writeCatalog
  use arg raw
  .Yaml~toYamlFile(raw, self~root || "/database.yaml")

::method registerTable private
  use arg name
  raw = self~readCatalog
  names = raw["tables"]
  if names == .nil then names = .array~new
  found = .false
  do existing over names
    if existing~string~caselessEquals(name~string) then found = .true
  end
  if \found then names~append(name)
  raw["tables"] = names
  self~writeCatalog(raw)

::method unregisterTable private
  use arg name
  raw = self~readCatalog
  names = raw["tables"]
  kept = .array~new
  if names \== .nil then do
    do existing over names
      if \existing~string~caselessEquals(name~string) then kept~append(existing)
    end
  end
  raw["tables"] = kept
  self~writeCatalog(raw)

::method createTable
  use arg name, columns, primaryKey = .nil, uniqueConstraints = .nil, separator = ",", nullToken = "\\N", foreignKeys = .nil, tombstoneHex = "FD", tombstoneThresholdBytes = 65536
  rs = .DatabaseResult~new(.DatabaseOperationType~CREATE_TABLE)
  if self~table(name) \== .nil then return rs~fail(.Error~ALREADYEXISTS, "Table already exists:" name)
  if columns == .nil then return rs~fail(.Error~SCHEMAERROR, "CREATE TABLE requires columns")
  if columns~items = 0 then return rs~fail(.Error~SCHEMAERROR, "CREATE TABLE requires columns")

  if foreignKeys \== .nil then do
    signal on syntax name createForeignKeyValidationError
    do fk over foreignKeys
      if fk~referencesTable~caselessEquals(name) then do; self~requireOwnKey(fk, columns, primaryKey, uniqueConstraints); iterate; end      /* dev23: EMP.MANAGER refers to EMP */
      parent = self~table(fk~referencesTable)
      if parent == .nil then raise syntax 93.900 additional("FOREIGN KEY parent table not found:" fk~referencesTable)
      if fk~referencesColumn == "" then do; if parent~definition~primaryKey~items \= 1 then raise syntax 93.900 additional("FOREIGN KEY names no column, and" fk~referencesTable "has no PRIMARY KEY of one column"); fk~referencesColumn = parent~definition~primaryKey[1]; end
      parentColumn = parent~definition~canonicalColumn(fk~referencesColumn)
      if parentColumn == .nil then raise syntax 93.900 additional("FOREIGN KEY parent column not found:" fk~referencesColumn)
      fk~referencesColumn = parentColumn

      parentIsKey = .false
      if parent~definition~primaryKey~items = 1 then do
        if parent~definition~primaryKey[1]~caselessEquals(parentColumn) then parentIsKey = .true
      end
      do uniqueKey over parent~definition~uniqueConstraints
        if uniqueKey~items = 1 then do
          if uniqueKey[1]~caselessEquals(parentColumn) then parentIsKey = .true
        end
      end
      if \parentIsKey then raise syntax 93.900 additional("FOREIGN KEY target must be PRIMARY KEY or UNIQUE:" fk~referencesTable || "." || parentColumn)

      childType = ""
      do childCol over columns
        if childCol~name~caselessEquals(fk~column) then childType = childCol~type
      end
      if childType = "" then raise syntax 93.900 additional("FOREIGN KEY child column not found:" fk~column)
      parentType = parent~definition~column(parentColumn)~type
      if childType \= parentType then raise syntax 93.900 additional("FOREIGN KEY column types must match")

      if fk~onDelete \= "RESTRICT" & fk~onDelete \= "NO ACTION" & fk~onDelete \= "CASCADE" & fk~onDelete \= "SET NULL" then raise syntax 93.900 additional("Unsupported FOREIGN KEY ON DELETE action:" fk~onDelete)
      if fk~onUpdate \= "RESTRICT" & fk~onUpdate \= "NO ACTION" & fk~onUpdate \= "CASCADE" & fk~onUpdate \= "SET NULL" then raise syntax 93.900 additional("Unsupported FOREIGN KEY ON UPDATE action:" fk~onUpdate)
      if fk~onDelete = "SET NULL" | fk~onUpdate = "SET NULL" then do
        childNullable = .false
        do childCol over columns
          if childCol~name~caselessEquals(fk~column) then childNullable = childCol~nullable
        end
        if \childNullable then raise syntax 93.900 additional("FOREIGN KEY SET NULL requires nullable child column:" fk~column)
      end
    end
    signal off syntax
  end

  tablesPath = self~root || "/tables"
  tablePath = tablesPath || "/" || name
  call SysMkDir self~root
  call SysMkDir tablesPath
  mkdirRc = SysMkDir(tablePath)
  if mkdirRc \= 0 then do
    if stream(tablePath, "c", "query exists") = "" then return rs~fail(.Error~STORAGEERROR, "Unable to create table directory")
  end

  raw = .table~new
  raw["name"] = name
  raw["generation"] = 0
  raw["rowCount"] = 0
  storage = .table~new
  storage["format"] = "delimited"
  delimiter = .DelimiterDefinition~new(separator)
  storage["separator"] = delimiter~yamlValue
  storage["header"] = .true
  storage["nullToken"] = nullToken
  storage["escapes"] = .true                 /* dev18: see DelimitedTableStorage~stored */
  storage["tombstoneHex"] = tombstoneHex
  storage["tombstoneThresholdBytes"] = tombstoneThresholdBytes
  raw["storage"] = storage

  yamlCols = .array~new
  do col over columns
    item = .table~new
    item["name"] = col~name
    item["type"] = col~type
    item["nullable"] = col~nullable
    if col~unique then item["unique"] = .true
    if col~primaryKey then item["primaryKey"] = .true
    if col~length \== .nil then item["length"] = col~length
    if col~fixed then item["fixed"] = .true
    if col~padded then item["padded"] = .true
    if col~caseless then item["caseless"] = .true
    if col~precision \== .nil then item["precision"] = col~precision
    if col~scale \== .nil then item["scale"] = col~scale
    if col~default \== .nil then item["default"] = col~default~encodeBase64; if col~checks \== .nil then do; l = .array~new; do x over col~checks; l~append(x~encodeBase64); end; item["checks"] = l~makeString("L", " "); end      /* in base 64: any sign may stand in them */
    yamlCols~append(item)
  end
  raw["columns"] = yamlCols
  if foreignKeys \== .nil then do
    if foreignKeys~items > 0 then do
      yamlFks = .array~new
      do fk over foreignKeys
        item = .table~new
        item["column"] = fk~column
        item["referencesTable"] = fk~referencesTable
        item["referencesColumn"] = fk~referencesColumn
        item["onDelete"] = fk~onDelete
        item["onUpdate"] = fk~onUpdate
        yamlFks~append(item)
      end
      raw["foreignKeys"] = yamlFks
    end
  end
  if primaryKey \== .nil then do
    if primaryKey~items > 0 then raw["primaryKey"] = primaryKey
  end
  if uniqueConstraints \== .nil then do
    if uniqueConstraints~items > 0 then raw["unique"] = uniqueConstraints
  end

  .Yaml~toYamlFile(raw, tablePath || "/table.yaml")
  empty = .array~new
  t = self~table(name)
  if t == .nil then return rs~fail(.Error~STORAGEERROR, "Created table could not be reopened")
  t~storage~writeRows(empty)
  self~registerTable(name)
  if foreignKeys \== .nil then ignore = self~installForeignKeyRulesForTable(name)
  rs~affectedRows = 0
  return rs
createForeignKeyValidationError:
  conditionObject = condition("O")
  signal off syntax
  messageText = conditionObject["MESSAGE"]
  if messageText == .nil | messageText = "" then messageText = conditionObject["ADDITIONAL"]
  return rs~fail(.Error~CONSTRAINT, messageText~string)

::method requireOwnKey private
  use strict arg fk, columns, primaryKey, uniques
  names = .directory~new; do c over columns; names[c~name~upper] = c; end; keys = .array~new; if primaryKey \== .nil then keys~append(primaryKey); if uniques \== .nil then keys~appendAll(uniques); do c over columns; if c~primaryKey | c~unique then keys~append(.array~of(c~name)); end
  if fk~referencesColumn == "" then if primaryKey \== .nil then if primaryKey~items = 1 then fk~referencesColumn = primaryKey[1]
  child = names[fk~column~upper]; parent = names[fk~referencesColumn~upper]; if child == .nil then raise syntax 93.900 additional("FOREIGN KEY child column not found:" fk~column); if parent == .nil then raise syntax 93.900 additional("FOREIGN KEY parent column not found:" fk~referencesColumn)
  fk~column = child~name; fk~referencesColumn = parent~name; if child~type \= parent~type then raise syntax 93.900 additional("FOREIGN KEY column types must match")
  good = .false; do k over keys; if k~items = 1 then if k[1]~caselessEquals(parent~name) then good = .true; end; if \good then raise syntax 93.900 additional("FOREIGN KEY target must be PRIMARY KEY or UNIQUE:" fk~referencesTable || "." || parent~name)
  if wordPos(fk~onDelete~changeStr(" ", "_"), "CASCADE SET_NULL") > 0 | wordPos(fk~onUpdate~changeStr(" ", "_"), "CASCADE SET_NULL") > 0 then raise syntax 93.900 additional("A FOREIGN KEY of a table to itself takes NO ACTION or RESTRICT here")
::method dropTable
  use arg name
  rs = .DatabaseResult~new(.DatabaseOperationType~DROP_TABLE)
  t = self~table(name)
  if t == .nil then return rs~fail(.Error~NOTFOUND, "Table not found:" name)
  call SysFileDelete t~path || "/data"
  call SysFileDelete t~path || "/data.new"
  call SysFileDelete t~path || "/data.old"
  call SysFileTree t~path || "/journal/*", journalFiles., "FO"
  do i = 1 to journalFiles.0
    call SysFileDelete journalFiles.i
  end
  call SysRmDir t~path || "/journal"
  call SysFileTree t~path || "/indexes/*", indexFiles., "FO"
  do i = 1 to indexFiles.0
    call SysFileDelete indexFiles.i
  end
  call SysRmDir t~path || "/indexes"
  self~removeJoinMapsForTable(name)
  call SysFileDelete t~path || "/table.yaml"
  rmRc = SysRmDir(t~path)
  if rmRc \= 0 then return rs~fail(.Error~STORAGEERROR, "Unable to remove table directory")
  self~unregisterTable(name)
  return rs

::method removeJoinMapsForTable private
  use arg tableName
  joinRoot = self~root || "/joinmaps"
  call SysFileTree joinRoot || "/*.yaml", joinFiles., "FO"
  do i = 1 to joinFiles.0
    raw = .Yaml~new~parseFile(joinFiles.i)
    remove = .false
    if raw["leftTable"] \== .nil then do
      if raw["leftTable"]~string~caselessEquals(tableName~string) then remove = .true
    end
    if raw["rightTable"] \== .nil then do
      if raw["rightTable"]~string~caselessEquals(tableName~string) then remove = .true
    end
    if remove then call SysFileDelete joinFiles.i
  end
  return 0

::method selectAll
  use arg tableName
  return self~selectWhere(tableName, .nil)

::method selectWhere
  use arg tableName, predicate
  rs = .DatabaseResult~new(.DatabaseOperationType~SELECT)
  t = self~table(tableName)
  if t == .nil then return rs~fail(.Error~NOTFOUND, "Table not found:" tableName)
  rs~snapshotGeneration = t~generation

  if predicate \== .nil then do
    if predicate~isA(.SQLComparisonPredicate) then do
      if predicate~operator = "=" then do
        planned = self~selectEqualityWithIndex(t, predicate, rs~snapshotGeneration)
        if planned \== .nil then do
          rs~rows = planned["rows"]
          rs~accessPath = planned["accessPath"]
          rs~rowsScanned = planned["rowsScanned"]
          rs~indexedThrough = planned["indexedThrough"]
          rs~affectedRows = rs~rows~items
          return rs
        end
      end
    end
  end

  allRows = t~storage~readRows
  rs~rowsScanned = allRows~items
  rs~accessPath = "TABLE_SCAN"
  found = .array~new
  do row over allRows
    if predicate == .nil then found~append(row)
    else if predicate~evaluate(row, t~definition) == .true then found~append(row)
  end
  rs~rows = found
  rs~affectedRows = found~items
  return rs

::method selectEqualityWithIndex private
  use arg t, predicate, snapshotGeneration
  canonical = t~definition~canonicalColumn(predicate~column)
  if canonical == .nil then return .nil
  snap = self~indexSnapshot(t~definition~name, canonical)
  if snap == .nil then return .nil
  relation = snap~relationTo(snapshotGeneration)
  if relation = "AHEAD_INVALID" then return .nil
  col = t~definition~column(canonical)
  signal on syntax name indexPlanFailure
  wanted = col~coerce(predicate~value)
  signal off syntax

  if relation = "CURRENT" then do
    rows = snap~lookupRows(wanted)
    if self~table(t~definition~name)~generation \= snapshotGeneration then return .nil
    return self~plannedRows(rows, "INDEX_CURRENT", rows~items, snap~indexedThrough)
  end

  rows = self~reconcileIndexRows(t, snap, canonical, wanted, snapshotGeneration)
  if rows == .nil then return .nil
  if self~table(t~definition~name)~generation \= snapshotGeneration then return .nil
  return self~plannedRows(rows, "INDEX_DELTA", rows~items, snap~indexedThrough)
indexPlanFailure:
  signal off syntax
  return .nil

::method plannedRows private
  use arg rows, accessPath, rowsScanned, indexedThrough
  out = .table~new
  out["rows"] = rows
  out["accessPath"] = accessPath
  out["rowsScanned"] = rowsScanned
  out["indexedThrough"] = indexedThrough
  return out

::method reconcileIndexRows private
  use arg t, snap, canonical, wanted, snapshotGeneration
  candidates = .table~new
  do row over snap~lookupRows(wanted)
    candidates[t~primaryKeySignature(row)] = row
  end
  startGeneration = snap~indexedThrough + 1
  do generation = startGeneration to snapshotGeneration
    journal = self~readJournal(t, generation)
    if journal == .nil then return .nil
    changes = journal["changes"]
    if changes == .nil then return .nil
    do change over changes
      beforeRaw = change["before"]
      if beforeRaw \== .nil then do
        beforeRow = .DatabaseRow~new(beforeRaw)
        beforeValue = beforeRow[canonical]
        if self~valueEquals(t~definition~column(canonical), beforeValue, wanted) then do
          candidates~remove(t~primaryKeySignature(beforeRow))
        end
      end
      afterRaw = change["after"]
      if afterRaw \== .nil then do
        afterRow = .DatabaseRow~new(afterRaw)
        afterValue = afterRow[canonical]
        if self~valueEquals(t~definition~column(canonical), afterValue, wanted) then do
          candidates[t~primaryKeySignature(afterRow)] = afterRow
        end
      end
    end
  end
  rows = .array~new
  do sig over candidates
    row = candidates[sig]
    if .SQLComparisonPredicate~new(canonical, "=", wanted)~evaluate(row, t~definition) == .true then rows~append(row)
  end
  return rows

::method valueEquals private
  use arg column, actual, wanted
  if actual == .nil then return .false
  if wanted == .nil then return .false
  return column~compare(actual, "=", wanted)

::method readJournal private
  use arg t, generation
  fileName = generation~format(10,0)~strip~changestr(" ", "0") || ".yaml"
  path = t~path || "/journal/" || fileName
  if stream(path, "c", "query exists") = "" then return .nil
  raw = .Yaml~new~parseFile(path)
  if raw["generation"] \= generation then return .nil
  return raw

::method selectWhereEquals
  use arg tableName, column, wanted
  return self~selectWhere(tableName, .SQLComparisonPredicate~new(column, "=", wanted))

::method insert
  use arg tableName, values
  rs = .DatabaseResult~new(.DatabaseOperationType~INSERT)
  t = self~table(tableName)
  if t == .nil then return rs~fail(.Error~NOTFOUND, "Table not found:" tableName)
  signal on syntax name insertError
  rs~affectedRows = t~insert(values)
  signal off syntax
  return rs
insertError:
  conditionObject = condition("O")
  signal off syntax
  messageText = conditionObject["MESSAGE"]
  if messageText == .nil | messageText = "" then messageText = conditionObject["ADDITIONAL"]
  if messageText == .nil then messageText = "Constraint operation failed"
  return rs~fail(.Error~CONSTRAINT, messageText~string)

::method insertMany
  use arg tableName, valuesRows
  rs = .DatabaseResult~new(.DatabaseOperationType~INSERT)
  t = self~table(tableName)
  if t == .nil then return rs~fail(.Error~NOTFOUND, "Table not found:" tableName)
  signal on syntax name insertManyError
  rs~affectedRows = t~insertMany(valuesRows)
  signal off syntax
  return rs
insertManyError:
  conditionObject = condition("O")
  signal off syntax
  messageText = conditionObject["MESSAGE"]
  if messageText == .nil | messageText = "" then messageText = conditionObject["ADDITIONAL"]
  if messageText == .nil then messageText = "Constraint operation failed"
  return rs~fail(.Error~CONSTRAINT, messageText~string)

::method updateWhere
  use arg tableName, predicate, assignments
  if self~mutationGraph == .nil then do
    if self~requiresMutationGraph(tableName, "UPDATE") then do
      graph = self~stagedMutationGraph
      return graph~updateWhereAndCommit(tableName, predicate, assignments)
    end
  end
  rs = .DatabaseResult~new(.DatabaseOperationType~UPDATE)
  t = self~table(tableName)
  if t == .nil then return rs~fail(.Error~NOTFOUND, "Table not found:" tableName)
  signal on syntax name updateError
  rs~affectedRows = t~updateWhere(predicate, assignments)
  signal off syntax
  return rs
updateError:
  conditionObject = condition("O")
  signal off syntax
  messageText = conditionObject["MESSAGE"]
  if messageText == .nil | messageText = "" then messageText = conditionObject["ADDITIONAL"]
  if messageText == .nil then messageText = "Constraint operation failed"
  return rs~fail(.Error~CONSTRAINT, messageText~string)

/* All rows of a computed UPDATE in one pass (dev15).  .nil: not here (other tables follow this one by a
   foreign key, and that goes by the mutation graph); the caller then goes row by row, as before. */
::method updateMoved                          /* the foreign keys of a table whose parents got other keys, all at once (dev23) */
  use strict arg tableName, column, moved
  return self~updateComputed(tableName, .DatabaseMovedValues~new(self~table(tableName)~definition~column(column), moved))
::method updateComputed
  use arg tableName, computer
  if self~mutationGraph == .nil then do
    if self~requiresMutationGraph(tableName, "UPDATE") then return self~stagedMutationGraph~updateComputedAndCommit(tableName, computer)      /* dev23: row by row, one row failed after others were changed */
  end
  rs = .DatabaseResult~new(.DatabaseOperationType~UPDATE)
  t = self~table(tableName)
  if t == .nil then return rs~fail(.Error~NOTFOUND, "Table not found:" tableName)
  signal on syntax name computedError
  rs~affectedRows = t~updateWhere(.nil, .table~new, computer)
  signal off syntax
  return rs
computedError:
  conditionObject = condition("O")
  signal off syntax
  messageText = conditionObject["MESSAGE"]
  if messageText == .nil | messageText = "" then messageText = conditionObject["ADDITIONAL"]
  if messageText == .nil then messageText = "Constraint operation failed"
  return rs~fail(.Error~CONSTRAINT, messageText~string)

::method updateWhereEquals
  use arg tableName, whereColumn, wanted, assignments
  return self~updateWhere(tableName, .SQLComparisonPredicate~new(whereColumn, "=", wanted), assignments)

::method deleteWhere
  use arg tableName, predicate
  if self~mutationGraph == .nil then do
    if self~requiresMutationGraph(tableName, "DELETE") then do
      graph = self~stagedMutationGraph
      return graph~deleteWhereAndCommit(tableName, predicate)
    end
  end
  rs = .DatabaseResult~new(.DatabaseOperationType~DELETE)
  t = self~table(tableName)
  if t == .nil then return rs~fail(.Error~NOTFOUND, "Table not found:" tableName)
  signal on syntax name deleteError
  rs~affectedRows = t~deleteWhere(predicate)
  signal off syntax
  return rs
deleteError:
  conditionObject = condition("O")
  signal off syntax
  messageText = conditionObject["MESSAGE"]
  if messageText == .nil | messageText = "" then messageText = conditionObject["ADDITIONAL"]
  if messageText == .nil then messageText = "Constraint operation failed"
  return rs~fail(.Error~CONSTRAINT, messageText~string)

::method deleteWhereEquals
  use arg tableName, whereColumn, wanted
  return self~deleteWhere(tableName, .SQLComparisonPredicate~new(whereColumn, "=", wanted))



::method queryPatternLog
  return self~queryLog

::method indexSnapshot
  use arg tableName, column
  t = self~table(tableName)
  if t == .nil then return .nil
  canonical = t~definition~canonicalColumn(column)
  if canonical == .nil then return .nil
  path = t~path || "/indexes/idx_" || canonical~translate || ".yaml"
  if stream(path, "c", "query exists") = "" then return .nil
  return .DatabaseIndexSnapshot~new(path)

::method beginBuild
  use arg key
  return self~runtime~beginBuild(self~root, key)

::method buildFinished
  use arg key
  return self~runtime~buildFinished(self~root, key)

::method buildInFlight
  use arg key
  return self~runtime~buildInFlight(self~root, key)

::method startIndexBuild
  use arg tableName, column
  t = self~table(tableName)
  if t == .nil then return .nil
  canonical = t~definition~canonicalColumn(column)
  if canonical == .nil then return .nil
  key = "INDEX." || t~definition~name~translate || "." || canonical~translate
  if \self~beginBuild(key) then return .nil
  return .DatabaseIndexer~new(t, canonical, self, key)~start

::method adviseIndexes
  use arg threshold = 3
  messages = .array~new
  do candidate over self~queryPatternLog~candidates(threshold)
    if self~indexSnapshot(candidate["table"], candidate["column"]) == .nil then do
      msg = self~startIndexBuild(candidate["table"], candidate["column"])
      if msg \== .nil then messages~append(msg)
    end
  end
  return messages

::method adviseJoinMaps
  use arg threshold = 3
  messages = .array~new
  do candidate over self~queryPatternLog~joinCandidates(threshold)
    snap = self~joinMapSnapshot(candidate["leftTable"], candidate["leftColumn"], candidate["rightTable"], candidate["rightColumn"])
    if snap == .nil then do
      msg = self~startJoinMapBuild(candidate["leftTable"], candidate["leftColumn"], candidate["rightTable"], candidate["rightColumn"])
      if msg \== .nil then messages~append(msg)
    end
  end
  return messages

::method startJoinMapBuild
  use arg leftTableName, leftColumn, rightTableName, rightColumn
  leftTable = self~table(leftTableName)
  rightTable = self~table(rightTableName)
  if leftTable == .nil then return .nil
  if rightTable == .nil then return .nil
  leftCanonical = leftTable~definition~canonicalColumn(leftColumn)
  rightCanonical = rightTable~definition~canonicalColumn(rightColumn)
  if leftCanonical == .nil then return .nil
  if rightCanonical == .nil then return .nil
  key = "JOIN." || leftTable~definition~name~translate || "." || leftCanonical~translate || "." || rightTable~definition~name~translate || "." || rightCanonical~translate
  if \self~beginBuild(key) then return .nil
  root = self~root || "/joinmaps"
  return .DatabaseJoinMapBuilder~new(leftTable, leftCanonical, rightTable, rightCanonical, root, self, key)~start

::method joinMapPath private
  use arg leftTableName, leftColumn, rightTableName, rightColumn
  return self~root || "/joinmaps/" || leftTableName || "_" || leftColumn || "__" || rightTableName || "_" || rightColumn || ".yaml"

::method joinMapSnapshot
  use arg leftTableName, leftColumn, rightTableName, rightColumn
  leftTable = self~table(leftTableName)
  rightTable = self~table(rightTableName)
  if leftTable == .nil then return .nil
  if rightTable == .nil then return .nil
  leftCanonical = leftTable~definition~canonicalColumn(leftColumn)
  rightCanonical = rightTable~definition~canonicalColumn(rightColumn)
  if leftCanonical == .nil then return .nil
  if rightCanonical == .nil then return .nil
  path = self~joinMapPath(leftTable~definition~name, leftCanonical, rightTable~definition~name, rightCanonical)
  if stream(path, "c", "query exists") = "" then return .nil
  return .DatabaseJoinMapSnapshot~new(path)

::method tableRowCount
  use arg tableName
  t = self~table(tableName)
  if t == .nil then return .nil
  return t~definition~rowCount

::method currentIndexCandidateCount
  use arg tableName, column, wanted
  t = self~table(tableName)
  if t == .nil then return .nil
  snap = self~indexSnapshot(tableName, column)
  if snap == .nil then return .nil
  if snap~relationTo(t~generation) \= "CURRENT" then return .nil
  return snap~lookupRows(wanted)~items

::method selectJoin
  use arg leftTableName, leftColumn, rightTableName, rightColumn
  rs = .DatabaseResult~new(.DatabaseOperationType~SELECT)
  leftTable = self~table(leftTableName)
  rightTable = self~table(rightTableName)
  if leftTable == .nil then return rs~fail(.Error~NOTFOUND, "Table not found:" leftTableName)
  if rightTable == .nil then return rs~fail(.Error~NOTFOUND, "Table not found:" rightTableName)
  leftCanonical = leftTable~definition~canonicalColumn(leftColumn)
  rightCanonical = rightTable~definition~canonicalColumn(rightColumn)
  if leftCanonical == .nil then return rs~fail(.Error~SCHEMAERROR, "Unknown join column:" leftColumn)
  if rightCanonical == .nil then return rs~fail(.Error~SCHEMAERROR, "Unknown join column:" rightColumn)

  /* dev17: a join map is kept by the characters; a CHAR or a Db2 VARCHAR is joined without the blanks at its end */
  if self~joinWithoutBlanks(leftTable, leftCanonical, rightTable, rightCanonical) | self~joinWithoutCase(leftTable, leftCanonical, rightTable, rightCanonical) then return self~joinByAuthoritativeScan(leftTable, leftCanonical, rightTable, rightCanonical)

  leftGeneration = leftTable~generation
  rightGeneration = rightTable~generation
  snap = self~joinMapSnapshot(leftTableName, leftCanonical, rightTableName, rightCanonical)
  if snap \== .nil then do
    relation = snap~relationTo(leftGeneration, rightGeneration)
    if relation = "CURRENT" then do
      rows = self~rowsFromJoinMap(leftTable, rightTable, snap~leftRows, snap~rightRows)
      if self~table(leftTableName)~generation = leftGeneration then do
        if self~table(rightTableName)~generation = rightGeneration then do
          rs~rows = rows
          rs~affectedRows = rows~items
          rs~accessPath = "JOIN_MAP_CURRENT"
          rs~rowsScanned = snap~rowSnapshotCount
          rs~leftIndexedThrough = snap~leftIndexedThrough
          rs~rightIndexedThrough = snap~rightIndexedThrough
          return rs
        end
      end
    end
    else if relation = "BEHIND" then do
      reconciled = self~reconcileJoinMap(leftTable, rightTable, snap, leftGeneration, rightGeneration)
      if reconciled \== .nil then do
        if self~table(leftTableName)~generation = leftGeneration then do
          if self~table(rightTableName)~generation = rightGeneration then do
            rows = self~rowsFromJoinMap(leftTable, rightTable, reconciled["left"], reconciled["right"])
            rs~rows = rows
            rs~affectedRows = rows~items
            rs~accessPath = "JOIN_MAP_DELTA"
            rs~rowsScanned = reconciled["rowsScanned"]
            rs~leftIndexedThrough = snap~leftIndexedThrough
            rs~rightIndexedThrough = snap~rightIndexedThrough
            return rs
          end
        end
      end
    end
  end

  return self~joinByAuthoritativeScan(leftTable, leftCanonical, rightTable, rightCanonical)

::method selectJoinWithSidePredicate
  use arg leftTableName, leftColumn, rightTableName, rightColumn, side, predicate
  leftTable = self~table(leftTableName)
  rightTable = self~table(rightTableName)
  if leftTable == .nil then return .DatabaseResult~new(.DatabaseOperationType~SELECT)~fail(.Error~NOTFOUND, "Table not found:" leftTableName)
  if rightTable == .nil then return .DatabaseResult~new(.DatabaseOperationType~SELECT)~fail(.Error~NOTFOUND, "Table not found:" rightTableName)
  leftCanonical = leftTable~definition~canonicalColumn(leftColumn)
  rightCanonical = rightTable~definition~canonicalColumn(rightColumn)
  if leftCanonical == .nil then return .DatabaseResult~new(.DatabaseOperationType~SELECT)~fail(.Error~SCHEMAERROR, "Unknown join column:" leftColumn)
  if rightCanonical == .nil then return .DatabaseResult~new(.DatabaseOperationType~SELECT)~fail(.Error~SCHEMAERROR, "Unknown join column:" rightColumn)

  if side = "LEFT" then do
    filtered = self~selectWhere(leftTableName, predicate)
    if filtered~status \= .Error~SUCCESS then return filtered
    leftRows = filtered~rows
    rightRows = rightTable~storage~readRows
    sidePath = filtered~accessPath
  end
  else do
    filtered = self~selectWhere(rightTableName, predicate)
    if filtered~status \= .Error~SUCCESS then return filtered
    leftRows = leftTable~storage~readRows
    rightRows = filtered~rows
    sidePath = filtered~accessPath
  end

  rs = self~joinMaterializedRows(leftTable, leftCanonical, leftRows, rightTable, rightCanonical, rightRows)
  rs~accessPath = "JOIN_PREFILTER_" || side || "_" || sidePath
  rs~rowsScanned = filtered~rowsScanned
  if side = "LEFT" then rs~rowsScanned += rightRows~items
  else rs~rowsScanned += leftRows~items
  rs~indexedThrough = filtered~indexedThrough
  return rs

::method selectCrossJoin
  use arg leftTableName, rightTableName
  leftTable = self~table(leftTableName)
  rightTable = self~table(rightTableName)
  if leftTable == .nil then return .DatabaseResult~new(.DatabaseOperationType~SELECT)~fail(.Error~NOTFOUND, "Table not found:" leftTableName)
  if rightTable == .nil then return .DatabaseResult~new(.DatabaseOperationType~SELECT)~fail(.Error~NOTFOUND, "Table not found:" rightTableName)
  leftRows = leftTable~storage~readRows
  rightRows = rightTable~storage~readRows
  return self~crossJoinMaterializedRows(leftTable, leftRows, rightTable, rightRows, "CROSS_TABLE_SCAN", leftRows~items + rightRows~items)

::method selectCrossJoinWithSidePredicate
  use arg leftTableName, rightTableName, side, predicate
  leftTable = self~table(leftTableName)
  rightTable = self~table(rightTableName)
  if leftTable == .nil then return .DatabaseResult~new(.DatabaseOperationType~SELECT)~fail(.Error~NOTFOUND, "Table not found:" leftTableName)
  if rightTable == .nil then return .DatabaseResult~new(.DatabaseOperationType~SELECT)~fail(.Error~NOTFOUND, "Table not found:" rightTableName)
  if side = "LEFT" then do
    filtered = self~selectWhere(leftTableName, predicate)
    if filtered~status \= .Error~SUCCESS then return filtered
    leftRows = filtered~rows
    rightRows = rightTable~storage~readRows
    scanned = filtered~rowsScanned + rightRows~items
  end
  else do
    filtered = self~selectWhere(rightTableName, predicate)
    if filtered~status \= .Error~SUCCESS then return filtered
    leftRows = leftTable~storage~readRows
    rightRows = filtered~rows
    scanned = filtered~rowsScanned + leftRows~items
  end
  path = "CROSS_PREFILTER_" || side || "_" || filtered~accessPath
  rs = self~crossJoinMaterializedRows(leftTable, leftRows, rightTable, rightRows, path, scanned)
  rs~indexedThrough = filtered~indexedThrough
  return rs

::method crossJoinMaterializedRows private
  use arg leftTable, leftRows, rightTable, rightRows, path, scanned
  rs = .DatabaseResult~new(.DatabaseOperationType~SELECT)
  out = .array~new
  do leftRow over leftRows
    do rightRow over rightRows
      out~append(self~qualifiedJoinRow(leftTable, leftRow, rightTable, rightRow))
    end
  end
  rs~rows = out
  rs~affectedRows = out~items
  rs~accessPath = path
  rs~rowsScanned = scanned
  return rs

::method joinMaterializedRows private
  use arg leftTable, leftColumn, leftRows, rightTable, rightColumn, rightRows
  blankFree = self~joinWithoutBlanks(leftTable, leftColumn, rightTable, rightColumn)
  caseFree = self~joinWithoutCase(leftTable, leftColumn, rightTable, rightColumn)
  rs = .DatabaseResult~new(.DatabaseOperationType~SELECT)
  buckets = .table~new
  do row over rightRows
    value = row[rightColumn]
    if value == .nil then iterate
    key = value~string
    if blankFree then key = key~strip("T")
    if caseFree then key = key~upper
    arr = buckets[key]
    if arr == .nil then arr = .array~new
    arr~append(row)
    buckets[key] = arr
  end
  out = .array~new
  do leftRow over leftRows
    value = leftRow[leftColumn]
    if value == .nil then iterate
    key = value~string
    if blankFree then key = key~strip("T")
    if caseFree then key = key~upper
    matches = buckets[key]
    if matches == .nil then iterate
    do rightRow over matches
      out~append(self~qualifiedJoinRow(leftTable, leftRow, rightTable, rightRow))
    end
  end
  rs~rows = out
  rs~affectedRows = out~items
  return rs

::method joinByAuthoritativeScan private
  use arg leftTable, leftColumn, rightTable, rightColumn
  blankFree = self~joinWithoutBlanks(leftTable, leftColumn, rightTable, rightColumn)
  caseFree = self~joinWithoutCase(leftTable, leftColumn, rightTable, rightColumn)
  rs = .DatabaseResult~new(.DatabaseOperationType~SELECT)
  leftRows = leftTable~storage~readRows
  rightRows = rightTable~storage~readRows
  buckets = .table~new
  do row over rightRows
    value = row[rightColumn]
    if value == .nil then iterate
    key = value~string
    if blankFree then key = key~strip("T")
    if caseFree then key = key~upper
    arr = buckets[key]
    if arr == .nil then arr = .array~new
    arr~append(row)
    buckets[key] = arr
  end
  out = .array~new
  do leftRow over leftRows
    value = leftRow[leftColumn]
    if value == .nil then iterate
    key = value~string
    if blankFree then key = key~strip("T")
    if caseFree then key = key~upper
    matches = buckets[key]
    if matches == .nil then iterate
    do rightRow over matches
      out~append(self~qualifiedJoinRow(leftTable, leftRow, rightTable, rightRow))
    end
  end
  rs~rows = out
  rs~affectedRows = out~items
  rs~accessPath = "JOIN_TABLE_SCAN"
  rs~rowsScanned = leftRows~items + rightRows~items
  rs~leftIndexedThrough = 0
  rs~rightIndexedThrough = 0
  return rs

/* dev17: is one of the two join columns a CHAR(n) or a VARCHAR of the Db2 personality?  Then AB and AB with blanks are one key. */
::method joinWithoutCase private              /* dev19: is one of the two join columns caseless? */
  use arg leftTable, leftColumn, rightTable, rightColumn
  signal on syntax name no
  l = leftTable~definition~column(leftColumn)
  r = rightTable~definition~column(rightColumn)
  if l \== .nil then if l~caseless == .true then return .true
  if r \== .nil then if r~caseless == .true then return .true
  return .false
no:
  return .false

::method joinWithoutBlanks private
  use arg leftTable, leftColumn, rightTable, rightColumn
  signal on syntax name no
  l = leftTable~definition~column(leftColumn)
  r = rightTable~definition~column(rightColumn)
  if l \== .nil then if l~fixed == .true | l~padded == .true then return .true
  if r \== .nil then if r~fixed == .true | r~padded == .true then return .true
  return .false
no:
  return .false

::method rowsFromJoinMap private
  use arg leftTable, rightTable, leftRowsByKey, rightRowsByKey
  out = .array~new
  do key over leftRowsByKey
    leftRows = leftRowsByKey[key]
    rightRows = rightRowsByKey[key]
    if rightRows == .nil then iterate
    do leftRow over leftRows
      do rightRow over rightRows
        out~append(self~qualifiedJoinRow(leftTable, leftRow, rightTable, rightRow))
      end
    end
  end
  return out

::method qualifiedJoinRow private
  use arg leftTable, leftRow, rightTable, rightRow
  values = .table~new
  leftName = leftTable~definition~name
  rightName = rightTable~definition~name
  do col over leftTable~definition~columns
    values[leftName || "." || col~name] = leftRow[col~name]
  end
  do col over rightTable~definition~columns
    values[rightName || "." || col~name] = rightRow[col~name]
  end
  return .DatabaseRow~new(values)

::method reconcileJoinMap private
  use arg leftTable, rightTable, snap, leftGeneration, rightGeneration
  leftState = self~copyJoinSide(snap~leftRows, leftTable)
  rightState = self~copyJoinSide(snap~rightRows, rightTable)
  scanned = snap~rowSnapshotCount

  leftState = self~reconcileJoinSide(leftTable, snap~leftColumn, leftState, snap~leftIndexedThrough + 1, leftGeneration)
  if leftState == .nil then return .nil
  rightState = self~reconcileJoinSide(rightTable, snap~rightColumn, rightState, snap~rightIndexedThrough + 1, rightGeneration)
  if rightState == .nil then return .nil

  out = .table~new
  out["left"] = self~joinStateToRows(leftState)
  out["right"] = self~joinStateToRows(rightState)
  out["rowsScanned"] = scanned + (leftGeneration - snap~leftIndexedThrough) + (rightGeneration - snap~rightIndexedThrough)
  return out

::method copyJoinSide private
  use arg rowsByKey, table
  state = .table~new
  do key over rowsByKey
    pkMap = .table~new
    do row over rowsByKey[key]
      pkMap[table~primaryKeySignature(row)] = row~copy
    end
    state[key] = pkMap
  end
  return state

::method reconcileJoinSide private
  use arg table, column, state, startGeneration, endGeneration
  if startGeneration > endGeneration then return state
  do generation = startGeneration to endGeneration
    journal = self~readJournal(table, generation)
    if journal == .nil then return .nil
    changes = journal["changes"]
    if changes == .nil then return .nil
    do change over changes
      beforeRaw = change["before"]
      if beforeRaw \== .nil then do
        beforeRow = .DatabaseRow~new(beforeRaw)
        self~removeJoinStateRow(state, table, column, beforeRow)
      end
      afterRaw = change["after"]
      if afterRaw \== .nil then do
        afterRow = .DatabaseRow~new(afterRaw)
        self~addJoinStateRow(state, table, column, afterRow)
      end
    end
  end
  return state

::method removeJoinStateRow private
  use arg state, table, column, row
  value = row[column]
  if value == .nil then return
  key = value~string
  pkMap = state[key]
  if pkMap == .nil then return
  pkMap~remove(table~primaryKeySignature(row))
  if pkMap~items = 0 then state~remove(key)

::method addJoinStateRow private
  use arg state, table, column, row
  value = row[column]
  if value == .nil then return
  key = value~string
  pkMap = state[key]
  if pkMap == .nil then pkMap = .table~new
  pkMap[table~primaryKeySignature(row)] = row
  state[key] = pkMap

::method joinStateToRows private
  use arg state
  rowsByKey = .table~new
  do key over state
    arr = .array~new
    pkMap = state[key]
    do sig over pkMap
      arr~append(pkMap[sig])
    end
    rowsByKey[key] = arr
  end
  return rowsByKey

::class DatabaseCostModel public
::method chooseJoinPlan
  use arg joinMapCost = .nil, prefilterCost = .nil
  if joinMapCost == .nil then do
    if prefilterCost == .nil then return "DEFAULT"
    return "PREFILTER"
  end
  if prefilterCost == .nil then return "JOIN_MAP"
  if prefilterCost < joinMapCost then return "PREFILTER"
  return "JOIN_MAP"

::method equalityPrefilterCost
  use arg candidateRows, otherRows
  if candidateRows == .nil then return .nil
  if otherRows == .nil then return .nil
  return candidateRows + otherRows

::class NoSQLServerRuntime subclass NoSQLAlchemyObject public
::attribute logs
::attribute builds
::attribute transactionPublishes
::attribute eventRegistries
::attribute primaryKeyCaches

::method init
  use arg alchemySealer = .nil, alchemyAuthority = .nil
  self~init:super("RUNTIME", alchemySealer, alchemyAuthority)
  self~registerNoSQLMethod("QUERYPATTERNLOG", "obtain a database query-pattern log", "READ")
  self~registerNoSQLMethod("EVENTREGISTRY", "obtain the database event registry", "READ")
  self~logs = .table~new
  self~builds = .table~new
  self~transactionPublishes = .table~new
  self~eventRegistries = .table~new
  self~primaryKeyCaches = .table~new

::method primaryKeyCache
  use arg root, table
  key = root || "::" || table~definition~name~translate
  guard on
  cache = self~primaryKeyCaches[key]
  if cache \== .nil then do
    if cache~generation = table~generation then do
      guard off
      return cache
    end
  end
  guard off

  rebuilt = .DatabasePrimaryKeyCache~new(table)

  guard on
  current = self~primaryKeyCaches[key]
  if current \== .nil then do
    if current~generation = table~generation then do
      guard off
      return current
    end
  end
  self~primaryKeyCaches[key] = rebuilt
  guard off
  return rebuilt

::method invalidatePrimaryKeyCache
  use arg root, tableName
  guard on
  self~primaryKeyCaches~remove(root || "::" || tableName~translate)
  guard off
  return .true

::method eventRegistry
  use arg root
  guard on
  registry = self~eventRegistries[root]
  if registry == .nil then do
    registry = .DatabaseEventRegistry~new(root)
    self~eventRegistries[root] = registry
  end
  guard off
  return registry

::method queryPatternLog
  use arg root
  guard on
  log = self~logs[root]
  if log == .nil then do
    log = .QueryPatternLog~new(root)
    self~logs[root] = log
  end
  guard off
  return log

::method beginBuild
  use arg root, key
  guard on
  fullKey = root || "::" || key
  if self~builds[fullKey] \== .nil then do
    guard off
    return .false
  end
  self~builds[fullKey] = .true
  guard off
  return .true

::method buildFinished
  use arg root, key
  guard on
  self~builds~remove(root || "::" || key)
  guard off
  return .true

::method buildInFlight
  use arg root, key
  guard on
  present = self~builds[root || "::" || key] \== .nil
  guard off
  return present


::method beginTransactionPublish
  use arg root, token
  guard on
  if self~transactionPublishes[root] \== .nil then do
    guard off
    return .false
  end
  self~transactionPublishes[root] = token
  guard off
  return .true

::method endTransactionPublish
  use arg root, token
  guard on
  current = self~transactionPublishes[root]
  if current \== .nil then do
    if current == token then self~transactionPublishes~remove(root)
  end
  guard off
  return .true

::class DatabasePrimaryKeyCache public
::attribute tableName
::attribute generation
::attribute entries
::attribute lastPhysicalLine
::attribute usable

::method init
  use arg table
  self~tableName = table~definition~name
  self~generation = table~generation
  self~entries = .table~new
  self~lastPhysicalLine = table~storage~physicalLineCount
  self~usable = table~definition~primaryKey~items = 1
  if \self~usable then return

  do located over table~storage~readLocatedRows
    row = located["row"]
    sig = table~primaryKeySignature(row)
    entry = .table~new
    entry["row"] = row
    entry["line"] = located["line"]
    entry["lineCount"] = located["lineCount"]
    /* Two rows with one key, from a version before dev12: this map would hide one of them. All rows are
       read then, as for a table without a cache. */
    if self~entries~hasIndex(sig) then do
      self~usable = .false
      return
    end
    self~entries[sig] = entry
  end

::method lookup
  use arg signature
  if \self~usable then return .nil
  return self~entries[signature]

::method contains
  use arg signature
  if \self~usable then return .false
  return self~entries[signature] \== .nil

::method add
  use arg signature, row, line, lineCount, newGeneration
  if \self~usable then return .false
  entry = .table~new
  entry["row"] = row
  entry["line"] = line
  entry["lineCount"] = lineCount
  self~entries[signature] = entry
  if line > self~lastPhysicalLine then self~lastPhysicalLine = line
  self~generation = newGeneration
  return .true

::method remove
  use arg signature, newGeneration
  if self~usable then self~entries~remove(signature)
  self~generation = newGeneration
  return .true

::method replace
  use arg oldSignature, newSignature, row, line, lineCount, newGeneration
  if \self~usable then return .false
  self~entries~remove(oldSignature)
  entry = .table~new
  entry["row"] = row
  entry["line"] = line
  entry["lineCount"] = lineCount
  self~entries[newSignature] = entry
  if line > self~lastPhysicalLine then self~lastPhysicalLine = line
  self~generation = newGeneration
  return .true

::class DatabaseForeignKeyDefinition public
::attribute column
::attribute referencesTable
::attribute referencesColumn
::attribute onDelete
::attribute onUpdate

::method init
  use arg column, referencesTable, referencesColumn, onDelete = "RESTRICT", onUpdate = "RESTRICT"
  self~column = column~string
  self~referencesTable = referencesTable~string
  self~referencesColumn = referencesColumn~string
  if onDelete == .nil | onDelete = "" then onDelete = "RESTRICT"
  if onUpdate == .nil | onUpdate = "" then onUpdate = "RESTRICT"
  self~onDelete = onDelete~string~translate
  self~onUpdate = onUpdate~string~translate

::class DatabaseForeignKeyRule public
::attribute engine
::attribute childTable
::attribute childColumn
::attribute parentTable
::attribute parentColumn
::attribute onDelete
::attribute onUpdate

::method init
  use arg engine, fk, childTable
  self~engine = engine
  self~childTable = childTable
  self~childColumn = fk~column
  self~parentTable = fk~referencesTable
  self~parentColumn = fk~referencesColumn
  self~onDelete = fk~onDelete
  self~onUpdate = fk~onUpdate

::method onDatabaseEvent
  use arg event
  select
    when event~type = .DatabaseEventType~BEFORE_INSERT then return self~validateChild(event)
    when event~type = .DatabaseEventType~BEFORE_UPDATE then do
      if event~tableName~caselessEquals(self~childTable) then do; good = self~validateChild(event); if \good | \self~childTable~caselessEquals(self~parentTable) then return good; end
      if event~tableName~caselessEquals(self~parentTable) then return self~protectParentUpdate(event)
    end
    when event~type = .DatabaseEventType~AFTER_UPDATE then do
      if event~tableName~caselessEquals(self~parentTable) then return self~cascadeParentUpdateAfter(event)
    end
    when event~type = .DatabaseEventType~BEFORE_DELETE then return self~protectParentDelete(event)
    otherwise nop
  end
  return .true

::method validateChild private
  use arg event
  if \event~tableName~caselessEquals(self~childTable) then return .true
  parent = event~engine~table(self~parentTable)
  if parent == .nil then do
    ignore = event~veto("FOREIGN KEY parent table not found: " || self~parentTable)
    return .false
  end
  parentCol = parent~definition~column(self~parentColumn)
  do change over event~changes
    after = change["after"]
    value = after[self~childColumn]
    if value == .nil then iterate
    found = .false; if self~childTable~caselessEquals(self~parentTable) then do x over event~changes; if parentCol~compare(x["after"][self~parentColumn], "=", value) then do; found = .true; leave; end; end      /* dev23: a row of the same statement */
    if \found & self~childTable~caselessEquals(self~parentTable) then do      /* and the key that this statement takes away is no parent */
      gone = .false; do x over event~changes; b = x["before"]; if b == .nil then iterate; if b[self~parentColumn] \== .nil then if parentCol~compare(b[self~parentColumn], "=", value) then do; gone = .true; leave; end; end
      if gone then do; ignore = event~veto("FOREIGN KEY constraint failed: " || self~childTable || "." || self~childColumn || " -> " || self~parentTable || "." || self~parentColumn); return .false; end
    end
    if \found then do prow over parent~storage~readRows
      if parentCol~compare(prow[self~parentColumn], "=", value) then do
        found = .true
        leave
      end
    end
    if \found then do
      ignore = event~veto("FOREIGN KEY constraint failed: " || self~childTable || "." || self~childColumn || " -> " || self~parentTable || "." || self~parentColumn)
      return .false
    end
  end
  return .true

::method protectParentDelete private
  use arg event
  if \event~tableName~caselessEquals(self~parentTable) then return .true
  child = event~engine~table(self~childTable)
  if child == .nil then return .true
  childCol = child~definition~column(self~childColumn)

  if self~onDelete = "CASCADE" | self~onDelete = "SET NULL" then do
    graph = event~mutationGraph
    if graph == .nil then do
      ignore = event~veto("FOREIGN KEY cascading action requires staged mutation graph")
      return .false
    end
    do change over event~changes
      before = change["before"]
      parentValue = before[self~parentColumn]
      if self~onDelete = "CASCADE" then graph~stageDeleteWhereEquals(self~childTable, self~childColumn, parentValue)
      else graph~stageSetNullWhereEquals(self~childTable, self~childColumn, parentValue)
      if graph~state = "FAILED" then do
        ignore = event~veto(graph~message)
        return .false
      end
    end
    return .true
  end

  if self~onDelete = "NO ACTION" | self~onDelete = "RESTRICT" then do
    do change over event~changes
      before = change["before"]
      parentValue = before[self~parentColumn]
      do crow over child~storage~readRows
        childValue = crow[self~childColumn]
        if childValue == .nil then iterate
        if childCol~compare(childValue, "=", parentValue) then do
          if self~childTable~caselessEquals(self~parentTable) then if self~goesToo(event, crow) then iterate
          ignore = event~veto("FOREIGN KEY restrict failed: " || self~childTable || "." || self~childColumn || " references " || self~parentTable || "." || self~parentColumn)
          return .false
        end
      end
    end
  end
  return .true

::method protectParentUpdate private
  use arg event
  if \event~tableName~caselessEquals(self~parentTable) then return .true
  child = event~engine~table(self~childTable)
  if child == .nil then return .true
  parent = event~engine~table(self~parentTable)
  parentCol = parent~definition~column(self~parentColumn)
  childCol = child~definition~column(self~childColumn)

  do change over event~changes
    before = change["before"]
    after = change["after"]
    oldValue = before[self~parentColumn]
    newValue = after[self~parentColumn]
    changed = .false
    if oldValue == .nil & newValue \== .nil then changed = .true
    else if oldValue \== .nil & newValue == .nil then changed = .true
    else if oldValue \== .nil & newValue \== .nil then changed = \parentCol~compare(oldValue, "=", newValue)
    if \changed then iterate

    if self~onUpdate = "CASCADE" | self~onUpdate = "SET NULL" then do
      if event~mutationGraph == .nil then do
        ignore = event~veto("FOREIGN KEY cascading update requires staged mutation graph")
        return .false
      end
      iterate
    end

    if self~onUpdate = "NO ACTION" | self~onUpdate = "RESTRICT" then do
      stays = .false; do x over event~changes; if x["after"][self~parentColumn] \== .nil then if parentCol~compare(x["after"][self~parentColumn], "=", oldValue) then do; stays = .true; leave; end; end; if stays then iterate      /* dev23: ID = ID + 1: another row has the old key now */
      do crow over child~storage~readRows
        childValue = crow[self~childColumn]
        if childValue == .nil then iterate
        if childCol~compare(childValue, "=", oldValue) then do
          if self~childTable~caselessEquals(self~parentTable) then if self~goesToo(event, crow) then iterate
          ignore = event~veto("FOREIGN KEY update restrict failed: " || self~childTable || "." || self~childColumn || " references " || self~parentTable || "." || self~parentColumn)
          return .false
        end
      end
    end
  end
  return .true

::method goesToo private                     /* is this row of a table that refers to itself among those that the statement removes or changes? */
  use strict arg event, row
  do x over event~changes; b = x["before"]; same = .true; do k over b; if \(row[k] == b[k]) then do; same = .false; leave; end; end; if same then do; if x["after"] == .nil then return .true; if \(x["after"][self~childColumn] == row[self~childColumn]) then return .true; end; end; return .false
::method cascadeParentUpdateAfter private
  use arg event
  if \event~tableName~caselessEquals(self~parentTable) then return .true
  if self~onUpdate \= "CASCADE" & self~onUpdate \= "SET NULL" then return .true
  graph = event~mutationGraph
  if graph == .nil then return .false

  parent = event~engine~table(self~parentTable)
  parentCol = parent~definition~column(self~parentColumn)
  moved = .array~new      /* dev23: all at once: with ID = ID + 1 the children of 1 went to 2, and then with those of 2 to 3 */
  do change over event~changes
    oldValue = change["before"][self~parentColumn]; newValue = change["after"][self~parentColumn]; if oldValue == .nil then iterate
    if newValue \== .nil then if parentCol~compare(oldValue, "=", newValue) then iterate
    if self~onUpdate = "SET NULL" then newValue = .nil; moved~append(.array~of(oldValue, newValue))
  end
  if moved~items > 0 then do; graph~stageMoved(self~childTable, self~childColumn, moved); if graph~state = "FAILED" then return .false; end
  return .true

::class DatabaseEventType public
::constant BEFORE_INSERT "BEFORE_INSERT"
::constant AFTER_INSERT  "AFTER_INSERT"
::constant BEFORE_UPDATE "BEFORE_UPDATE"
::constant AFTER_UPDATE  "AFTER_UPDATE"
::constant BEFORE_DELETE "BEFORE_DELETE"
::constant AFTER_DELETE  "AFTER_DELETE"
::constant BEFORE_COMMIT "BEFORE_COMMIT"
::constant AFTER_COMMIT  "AFTER_COMMIT"

::class DatabaseEvent public
::attribute type
::attribute phase
::attribute operation
::attribute tableName
::attribute changes
::attribute engine
::attribute vetoed
::attribute vetoMessage
::attribute canVeto
::attribute metadata
::attribute mutationGraph

::method init
  use arg type, tableName, operation, changes, engine, canVeto = .false
  self~type = type
  self~tableName = tableName
  self~operation = operation
  self~changes = changes
  self~engine = engine
  self~canVeto = canVeto
  self~vetoed = .false
  self~vetoMessage = ""
  self~metadata = .table~new
  self~mutationGraph = engine~mutationGraph
  if type~translate~startsWith("BEFORE_") then self~phase = "BEFORE"
  else self~phase = "AFTER"

::method veto
  use arg message = "Database event vetoed"
  if \self~canVeto then return .false
  self~vetoed = .true
  self~vetoMessage = message~string
  return .true

::method rowCount
  if self~changes == .nil then return 0
  return self~changes~items

::class DatabaseEventRegistration public
::attribute id
::attribute eventType
::attribute tableName
::attribute handler
::attribute enabled

::method init
  use arg id, eventType, tableName, handler
  self~id = id
  self~eventType = eventType~string~translate
  self~tableName = tableName~string
  self~handler = handler
  self~enabled = .true

::class DatabaseEventRegistry public
::attribute root
::attribute registrations
::attribute nextId
::attribute systemKeys

::method init
  use arg root
  self~root = root
  self~registrations = .array~new
  self~nextId = 1
  self~systemKeys = .table~new

::method on
  guard on
  use arg eventType, tableName, handler
  if handler == .nil then do
    guard off
    return .nil
  end
  id = self~nextId
  self~nextId = id + 1
  registration = .DatabaseEventRegistration~new(id, eventType, tableName, handler)
  self~registrations~append(registration)
  guard off
  return registration

::method onUnique
  guard on
  use arg key, eventType, tableName, handler
  existing = self~systemKeys[key]
  if existing \== .nil then do
    guard off
    return existing
  end
  id = self~nextId
  self~nextId = id + 1
  registration = .DatabaseEventRegistration~new(id, eventType, tableName, handler)
  self~registrations~append(registration)
  self~systemKeys[key] = registration
  guard off
  return registration

::method off
  guard on
  use arg registration
  if registration == .nil then do
    guard off
    return .false
  end
  do item over self~registrations
    if item == registration then do
      item~enabled = .false
      guard off
      return .true
    end
  end
  guard off
  return .false

::method dispatch
  use arg event
  -- Snapshot the registration list under guard; callbacks execute outside the
  -- guard so a handler may safely register/unregister other listeners.
  guard on
  snapshot = .array~new
  do item over self~registrations
    if item~enabled then snapshot~append(item)
  end
  guard off

  do item over snapshot
    if \item~enabled then iterate
    if \item~eventType~caselessEquals(event~type) then iterate
    if item~tableName \= "*" then do
      if \item~tableName~caselessEquals(event~tableName) then iterate
    end
    handler = item~handler
    if handler~hasMethod("ON_DATABASE_EVENT") then ignore = handler~on_database_event(event)
    else if handler~hasMethod("ONDATABASEEVENT") then ignore = handler~onDatabaseEvent(event)
    else raise syntax 93.900 additional("Database event handler requires onDatabaseEvent(event)")
    if event~vetoed then leave
  end
  return event

::class QueryPatternLog public
::attribute root

::method init
  use arg root
  self~root = root

::method record
  guard on
  use arg tableName, predicate, rowsScanned = 0, rowsReturned = 0
  if predicate == .nil then return .nil
  if \predicate~isA(.SQLComparisonPredicate) then return .nil
  if predicate~operator \= "=" then return .nil
  dir = self~root || "/querylog"
  call SysMkDir dir
  path = dir || "/patterns.yaml"
  if stream(path, "c", "query exists") \= "" then raw = .Yaml~new~parseFile(path)
  else raw = .table~new
  key = tableName~translate || "." || predicate~column~translate || ".EQ"
  item = raw[key]
  if item == .nil then do
    item = .table~new
    item["table"] = tableName
    item["column"] = predicate~column
    item["kind"] = "EQUALITY"
    item["operator"] = "="
    item["count"] = 0
    item["rowsScanned"] = 0
    item["rowsReturned"] = 0
  end
  item["count"] = item["count"] + 1
  item["rowsScanned"] = item["rowsScanned"] + rowsScanned
  item["rowsReturned"] = item["rowsReturned"] + rowsReturned
  raw[key] = item
  self~publish(raw, path)
  return item

::method recordJoin
  guard on
  use arg leftTable, leftColumn, rightTable, rightColumn, rowsScanned = 0, rowsReturned = 0
  dir = self~root || "/querylog"
  call SysMkDir dir
  path = dir || "/patterns.yaml"
  if stream(path, "c", "query exists") \= "" then raw = .Yaml~new~parseFile(path)
  else raw = .table~new
  key = "JOIN." || leftTable~translate || "." || leftColumn~translate || "." || rightTable~translate || "." || rightColumn~translate
  item = raw[key]
  if item == .nil then do
    item = .table~new
    item["kind"] = "JOIN"
    item["leftTable"] = leftTable
    item["leftColumn"] = leftColumn
    item["rightTable"] = rightTable
    item["rightColumn"] = rightColumn
    item["count"] = 0
    item["rowsScanned"] = 0
    item["rowsReturned"] = 0
  end
  item["count"] = item["count"] + 1
  item["rowsScanned"] = item["rowsScanned"] + rowsScanned
  item["rowsReturned"] = item["rowsReturned"] + rowsReturned
  raw[key] = item
  self~publish(raw, path)
  return item

::method publish private
  use arg raw, path
  tmp = path || ".new"
  old = path || ".old"
  .Yaml~toYamlFile(raw, tmp)
  call SysFileDelete old
  if stream(path, "c", "query exists") \= "" then call SysFileMove path, old
  moveRc = SysFileMove(tmp, path)
  if moveRc \= 0 then do
    if stream(old, "c", "query exists") \= "" then call SysFileMove old, path
    raise syntax 93.900 additional("Unable to publish query pattern log")
  end
  call SysFileDelete old
  return .true

::method candidates
  guard on
  use arg threshold = 3
  out = .array~new
  path = self~root || "/querylog/patterns.yaml"
  if stream(path, "c", "query exists") = "" then return out
  raw = .Yaml~new~parseFile(path)
  do key over raw
    item = raw[key]
    kind = item["kind"]
    if kind == .nil then kind = "EQUALITY"
    if kind = "EQUALITY" then do
      if item["count"] >= threshold then out~append(item)
    end
  end
  return out

::method joinCandidates
  guard on
  use arg threshold = 3
  out = .array~new
  path = self~root || "/querylog/patterns.yaml"
  if stream(path, "c", "query exists") = "" then return out
  raw = .Yaml~new~parseFile(path)
  do key over raw
    item = raw[key]
    if item["kind"] = "JOIN" then do
      if item["count"] >= threshold then out~append(item)
    end
  end
  return out

::class DatabaseIndexSnapshot public
::attribute name
::attribute tableName
::attribute column
::attribute indexedThrough
::attribute state
::attribute path
::attribute map
::attribute rowsMap

::method init
  use arg path
  self~path = path
  raw = .Yaml~new~parseFile(path)
  self~name = raw["name"]
  self~tableName = raw["table"]
  self~column = raw["column"]
  self~indexedThrough = raw["indexedThrough"]
  self~state = raw["state"]
  self~map = raw["map"]
  self~rowsMap = raw["rows"]
  if self~rowsMap == .nil then self~rowsMap = .table~new

::method lookup
  use arg key
  values = self~map[key~string]
  if values == .nil then return .array~new
  return values

::method lookupRows
  use arg key
  rawRows = self~rowsMap[key~string]
  out = .array~new
  if rawRows == .nil then return out
  do rawRow over rawRows
    out~append(.DatabaseRow~new(rawRow))
  end
  return out

::method relationTo
  use arg tableGeneration
  if self~indexedThrough = tableGeneration then return "CURRENT"
  if self~indexedThrough < tableGeneration then return "BEHIND"
  return "AHEAD_INVALID"

::class DatabaseIndexer public
::attribute table
::attribute column
::attribute indexRoot
::attribute state
::attribute indexedThrough

::attribute owner
::attribute buildKey

::method init
  use arg table, column, owner = .nil, buildKey = .nil
  self~table = table
  self~owner = owner
  self~buildKey = buildKey
  canonical = table~definition~canonicalColumn(column)
  if canonical == .nil then raise syntax 93.900 additional("Unknown index column:" column)
  if table~definition~primaryKey~items = 0 then raise syntax 93.900 additional("Adaptive indexes currently require a PRIMARY KEY")
  self~column = canonical
  self~indexRoot = table~path || "/indexes"
  self~state = "MISSING"
  self~indexedThrough = 0

::method start
  msg = .Message~new(self, "BUILD")
  msg~start
  return msg

::method build
  self~state = "BUILDING"
  stable = .false
  do attempt = 1 to 8 while \stable
    targetGeneration = self~table~generation
    rows = self~table~storage~readRows
    stable = self~table~generation = targetGeneration
  end
  if \stable then do
    self~state = "DEFERRED"
    if self~owner \== .nil then self~owner~buildFinished(self~buildKey)
    return .nil
  end
  indexMap = .table~new
  rowMap = .table~new
  do row over rows
    value = row[self~column]
    if value == .nil then iterate
    key = value~string
    refs = indexMap[key]
    if refs == .nil then refs = .array~new
    refs~append(self~table~primaryKeySignature(row))
    indexMap[key] = refs
    indexedRows = rowMap[key]
    if indexedRows == .nil then indexedRows = .array~new
    indexedRows~append(row~values~copy)
    rowMap[key] = indexedRows
  end
  call SysMkDir self~indexRoot
  name = "idx_" || self~column~translate
  tmp = self~indexRoot || "/" || name || ".yaml.new"
  final = self~indexRoot || "/" || name || ".yaml"
  raw = .table~new
  raw["name"] = name
  raw["type"] = "value-index"
  raw["table"] = self~table~definition~name
  raw["column"] = self~column
  raw["state"] = "USABLE"
  raw["indexedThrough"] = targetGeneration
  raw["targetGeneration"] = targetGeneration
  raw["map"] = indexMap
  raw["rows"] = rowMap
  .Yaml~toYamlFile(raw, tmp)
  call SysFileDelete final || ".old"
  if stream(final, "c", "query exists") \= "" then call SysFileMove final, final || ".old"
  moveRc = SysFileMove(tmp, final)
  if moveRc \= 0 then raise syntax 93.900 additional("Unable to publish index")
  call SysFileDelete final || ".old"
  self~indexedThrough = targetGeneration
  self~state = "USABLE"
  if self~owner \== .nil then self~owner~buildFinished(self~buildKey)
  return .DatabaseIndexSnapshot~new(final)

::class DatabaseJoinMapSnapshot public
::attribute path
::attribute leftTableName
::attribute leftColumn
::attribute leftIndexedThrough
::attribute rightTableName
::attribute rightColumn
::attribute rightIndexedThrough
::attribute state
::attribute map
::attribute leftRows
::attribute rightRows

::method init
  use arg path
  self~path = path
  raw = .Yaml~new~parseFile(path)
  self~leftTableName = raw["leftTable"]
  self~leftColumn = raw["leftColumn"]
  self~leftIndexedThrough = raw["leftIndexedThrough"]
  self~rightTableName = raw["rightTable"]
  self~rightColumn = raw["rightColumn"]
  self~rightIndexedThrough = raw["rightIndexedThrough"]
  self~state = raw["state"]
  self~map = raw["map"]
  self~leftRows = self~decodeSide(raw["leftRows"])
  self~rightRows = self~decodeSide(raw["rightRows"])

::method decodeSide private
  use arg rawSide
  out = .table~new
  if rawSide == .nil then return out
  do key over rawSide
    arr = .array~new
    rawRows = rawSide[key]
    if rawRows \== .nil then do rawRow over rawRows
      arr~append(.DatabaseRow~new(rawRow))
    end
    out[key] = arr
  end
  return out

::method relationTo
  use arg leftGeneration, rightGeneration
  if self~leftIndexedThrough > leftGeneration then return "AHEAD_INVALID"
  if self~rightIndexedThrough > rightGeneration then return "AHEAD_INVALID"
  if self~leftIndexedThrough = leftGeneration then do
    if self~rightIndexedThrough = rightGeneration then return "CURRENT"
  end
  return "BEHIND"

::method rowSnapshotCount
  count = 0
  do key over self~leftRows
    count += self~leftRows[key]~items
  end
  do key over self~rightRows
    count += self~rightRows[key]~items
  end
  return count

::class DatabaseJoinMapBuilder public
::attribute leftTable
::attribute leftColumn
::attribute rightTable
::attribute rightColumn
::attribute mapRoot
::attribute owner
::attribute buildKey

::method init
  use arg leftTable, leftColumn, rightTable, rightColumn, mapRoot, owner = .nil, buildKey = .nil
  self~leftTable = leftTable
  self~rightTable = rightTable
  self~owner = owner
  self~buildKey = buildKey
  if leftTable~definition~primaryKey~items = 0 then raise syntax 93.900 additional("Join maps currently require a left PRIMARY KEY")
  if rightTable~definition~primaryKey~items = 0 then raise syntax 93.900 additional("Join maps currently require a right PRIMARY KEY")
  self~leftColumn = leftTable~definition~canonicalColumn(leftColumn)
  self~rightColumn = rightTable~definition~canonicalColumn(rightColumn)
  if self~leftColumn == .nil then raise syntax 93.900 additional("Unknown left join column")
  if self~rightColumn == .nil then raise syntax 93.900 additional("Unknown right join column")
  self~mapRoot = mapRoot

::method start
  msg = .Message~new(self, "BUILD")
  msg~start
  return msg

::method build
  stable = .false
  do attempt = 1 to 8 while \stable
    leftGeneration = self~leftTable~generation
    rightGeneration = self~rightTable~generation
    leftSide = self~mapSide(self~leftTable, self~leftColumn)
    rightSide = self~mapSide(self~rightTable, self~rightColumn)
    stable = self~leftTable~generation = leftGeneration
    if stable then stable = self~rightTable~generation = rightGeneration
  end
  if \stable then do
    if self~owner \== .nil then self~owner~buildFinished(self~buildKey)
    return .nil
  end
  leftMap = leftSide["refs"]
  rightMap = rightSide["refs"]
  keys = .table~new
  do key over leftMap
    if rightMap[key] \== .nil then do
      entry = .table~new
      entry["left"] = leftMap[key]
      entry["right"] = rightMap[key]
      keys[key] = entry
    end
  end
  call SysMkDir self~mapRoot
  raw = .table~new
  raw["type"] = "join-map"
  raw["leftTable"] = self~leftTable~definition~name
  raw["leftColumn"] = self~leftColumn
  raw["leftIndexedThrough"] = leftGeneration
  raw["rightTable"] = self~rightTable~definition~name
  raw["rightColumn"] = self~rightColumn
  raw["rightIndexedThrough"] = rightGeneration
  raw["state"] = "USABLE"
  raw["map"] = keys
  raw["leftRows"] = leftSide["rows"]
  raw["rightRows"] = rightSide["rows"]
  name = self~leftTable~definition~name || "_" || self~leftColumn || "__" || self~rightTable~definition~name || "_" || self~rightColumn || ".yaml"
  tmp = self~mapRoot || "/" || name || ".new"
  path = self~mapRoot || "/" || name
  .Yaml~toYamlFile(raw, tmp)
  call SysFileDelete path || ".old"
  if stream(path, "c", "query exists") \= "" then call SysFileMove path, path || ".old"
  moveRc = SysFileMove(tmp, path)
  if moveRc \= 0 then raise syntax 93.900 additional("Unable to publish join map")
  call SysFileDelete path || ".old"
  if self~owner \== .nil then self~owner~buildFinished(self~buildKey)
  return path

::method mapSide private
  use arg table, column
  refsMap = .table~new
  rowsMap = .table~new
  do row over table~storage~readRows
    v = row[column]
    if v == .nil then iterate
    key = v~string
    refs = refsMap[key]
    if refs == .nil then refs = .array~new
    refs~append(self~pkSignature(table, row))
    refsMap[key] = refs
    rows = rowsMap[key]
    if rows == .nil then rows = .array~new
    rows~append(row~values~copy)
    rowsMap[key] = rows
  end
  side = .table~new
  side["refs"] = refsMap
  side["rows"] = rowsMap
  return side


::method pkSignature private
  use arg table, row
  return table~primaryKeySignature(row)

::class NoSQLServerSQL subclass NoSQLAlchemyObject public
::attribute engine

::attribute caselessTexts                  /* dev19: is a text column that this layer makes compared without regard to case?  A front for SQL Server or MySQL sets it. */
::attribute enforceLengths                 /* dev15: is a text that is too long for VARCHAR(n) or CHAR(n) refused, and CHAR filled?  The Db2 personality says yes */
::method init
  use arg engine, alchemySealer = .nil, alchemyAuthority = .nil
  self~enforceLengths = .false
  self~caselessTexts = .false
  self~init:super("SQL_EXECUTOR", alchemySealer, alchemyAuthority)
  self~registerNoSQLMethod("EXECUTE", "parse and execute one SQL statement", "UNKNOWN")
  self~registerNoSQLMethod("VERSION", "return backend version information", "READ")
  self~engine = engine

::method version
  return self~engine~version

::method execute
  use arg sql
  sink = .nil
  if self~engine~hasMethod("instrumentation") then sink = self~engine~instrumentation
  accepted = .directory~new
  accepted["sql_bytes"] = sql~string~length
  accepted["operation"] = sql~string~strip~word(1)~translate
  if sink \== .nil then do
    if sink~hasMethod("databaseEvent") then sink~databaseEvent(.NoSQLServerBuild~PRODUCT, "QUERY_ACCEPTED", accepted)
  end
  started = time("E")
  -- Optional engine-specific consistent-read boundary; no change to FILE,
  -- Object, JSON, read-only SQLite, or GeoPackage semantics.
  if self~engine~hasMethod("beginSQLStatement") then do
    preflight = self~engine~beginSQLStatement
    if preflight \== .nil then return preflight
  end
  rs = self~executeInternal(sql)
  elapsed = time("E") - started
  if self~engine~hasMethod("endSQLStatement") then self~engine~endSQLStatement
  if rs \== .nil then do
    if rs~hasMethod("instrumentation=") then rs~instrumentation = sink
  end
  if sink \== .nil then do
    if sink~hasMethod("databaseEvent") then do
      data = .directory~new
      data["seconds"] = elapsed
      data["operation"] = accepted["operation"]
      if rs \== .nil then do
        if rs~hasMethod("rowCount") then data["rows"] = rs~rowCount
        if rs~hasMethod("rowsScanned") then data["rows_scanned"] = rs~rowsScanned
        if rs~hasMethod("affectedRows") then data["affected_rows"] = rs~affectedRows
        if rs~hasMethod("accessPath") then data["access_path"] = rs~accessPath
        if rs~hasMethod("rows") then do
          if rs~rows~items > 0 then do
            firstRow = rs~rows[1]
            if firstRow~hasMethod("values") then data["fields"] = firstRow~values~items
          end
        end
      end
      if rs \== .nil & rs~hasMethod("status") then do
        if rs~status = .Error~SUCCESS then sink~databaseEvent(.NoSQLServerBuild~PRODUCT, "QUERY_COMPLETED", data)
        else sink~databaseEvent(.NoSQLServerBuild~PRODUCT, "QUERY_FAILED", data)
      end
      else sink~databaseEvent(.NoSQLServerBuild~PRODUCT, "QUERY_COMPLETED", data)
    end
  end
  return rs

::method executeInternal private
  use arg sql
  text = self~normalizeSQLGrammarWhitespace(sql~string)
  if text~right(1) = ";" then text = text~left(text~length - 1)~strip
  upper = text~translate

  signal on syntax name sqlSyntaxError
  select
    when upper~startsWith("CREATE TABLE ") then return self~executeCreateTable(text)
    when upper~startsWith("DROP TABLE ") then return self~executeDropTable(text)
    when upper~startsWith("WITH RECURSIVE ") then return self~executeRecursiveCTE(text)
    when upper~startsWith("WITH ") then return self~executeCTEQuery(text)
    when upper~startsWith("SELECT ") then do
      fetched = self~splitTopLevelFetchWithTies(text)
      if fetched["error"] \== .nil then return fetched["error"]
      limited = self~splitTopLevelLimit(fetched["sql"])
      if limited["error"] \== .nil then return limited["error"]
      if fetched["count"] \== .nil & limited["limit"] \== .nil then return self~sqlParseFailure("FETCH FIRST and LIMIT may not be combined")
      selectText = limited["sql"]
      if self~hasTopLevelSetOperation(selectText) then rs = self~executeSetSelect(selectText)
      else if self~hasTopLevelUnion(selectText) then rs = self~executeUnionSelect(selectText)
      else do
        sortBound = .nil
        if limited["limit"] \== .nil then sortBound = limited["offset"] + limited["limit"]
        rs = self~executeSelect(selectText, sortBound)
      end
      if rs~status \= .Error~SUCCESS then return rs
      if fetched["count"] \== .nil then return self~applyFetchWithTies(rs, fetched["count"], fetched["orderBy"])
      return self~applyLimitOffset(rs, limited["limit"], limited["offset"])
    end
    when upper~word(1) = "INSERT" & upper~word(2) = "INTO" then return self~executeInsert(text)
    when upper~startsWith("UPDATE ") then return self~executeUpdate(text)
    when upper~startsWith("DELETE FROM ") then return self~executeDelete(text)
    otherwise do
      firstWord = upper~word(1)
      if wordpos(firstWord, "CREATE DROP SELECT INSERT UPDATE DELETE ALTER BEGIN COMMIT ROLLBACK WITH EXPLAIN MERGE") = 0 then ,
        return self~sqlParseFailure("Unknown SQL statement keyword: " || firstWord)
      return self~sqlUnsupported("Unsupported SQL statement")
    end
  end
sqlSyntaxError:
  conditionObject = condition("O")
  signal off syntax
  messageText = conditionObject["MESSAGE"]
  if messageText == .nil | messageText = "" then messageText = conditionObject["ADDITIONAL"]
  if messageText == .nil then messageText = "SQL parser raised an ooRexx SYNTAX condition"
  return self~sqlParseFailure(messageText~string)

::method normalizeSQLGrammarWhitespace private
  use arg sqlText
  text = sqlText~string
  out = .MutableBuffer~new
  quote = ""
  pendingSpace = .false
  i = 1
  do while i <= text~length
    ch = text~substr(i, 1)
    if quote \= "" then do
      out~append(ch)
      if ch = quote then do
        doubled = .false
        if i < text~length then do
          if text~substr(i + 1, 1) = quote then doubled = .true
        end
        if doubled then do
          out~append(quote)
          i += 1
        end
        else quote = ""
      end
      i += 1
      iterate
    end

    if ch = "'" | ch = '"' then do
      if pendingSpace & out~length > 0 then out~append(" ")
      pendingSpace = .false
      quote = ch
      out~append(ch)
      i += 1
      iterate
    end

    if self~isSQLWhitespace(ch) then do
      pendingSpace = .true
      i += 1
      iterate
    end

    if pendingSpace & out~length > 0 then out~append(" ")
    pendingSpace = .false
    out~append(ch)
    i += 1
  end
  return out~string~strip

::method splitTopLevelFetchWithTies private
  use arg text
  out = .table~new
  out["sql"] = text
  out["count"] = .nil
  out["orderBy"] = ""
  out["error"] = .nil

  fetchPos = self~findTopLevelKeyword(text, " FETCH FIRST ")
  if fetchPos = 0 then return out

  clause = text~substr(fetchPos + 13)~strip
  base = text~left(fetchPos - 1)~strip
  words = clause~space~makeArray(" ")
  if words~items \= 4 then do
    out["error"] = self~sqlParseFailure("FETCH FIRST syntax is FETCH FIRST count ROWS WITH TIES")
    return out
  end
  if \datatype(words[1], "W") | words[1] < 0 then do
    out["error"] = self~sqlParseFailure("FETCH FIRST requires a non-negative integer")
    return out
  end
  if words[2]~translate \= "ROWS" | words[3]~translate \= "WITH" | words[4]~translate \= "TIES" then do
    out["error"] = self~sqlParseFailure("FETCH FIRST syntax is FETCH FIRST count ROWS WITH TIES")
    return out
  end

  orderPos = self~findTopLevelKeyword(base, " ORDER BY ")
  if orderPos = 0 then do
    out["error"] = self~sqlUnsupported("FETCH FIRST WITH TIES requires ORDER BY")
    return out
  end

  out["sql"] = base
  out["count"] = words[1]
  out["orderBy"] = base~substr(orderPos + 10)~strip
  return out

::method applyFetchWithTies private
  use arg rs, count, orderBy
  selected = .array~new
  if count = 0 | rs~rows~items = 0 then do
    rs~rows = selected
    rs~affectedRows = 0
    return rs
  end

  if count >= rs~rows~items then return rs

  do i = 1 to count
    selected~append(rs~rows[i])
  end

  boundary = rs~rows[count]
  i = count + 1
  do while i <= rs~rows~items
    if self~compareOrderRows(boundary, rs~rows[i], orderBy) \= 0 then leave
    selected~append(rs~rows[i])
    i += 1
  end

  rs~rows = selected
  rs~affectedRows = selected~items
  return rs

::method splitTopLevelLimit private
  use arg text
  out = .table~new
  out["sql"] = text
  out["limit"] = .nil
  out["offset"] = 0
  out["error"] = .nil

  limitPos = self~findTopLevelKeyword(text, " LIMIT ")
  if limitPos = 0 then return out

  clause = text~substr(limitPos + 7)~strip
  base = text~left(limitPos - 1)~strip
  if clause = "" then do
    out["error"] = self~sqlParseFailure("LIMIT requires a row count")
    return out
  end

  commaPos = clause~pos(",")
  if commaPos > 0 then do
    if clause~pos(",", commaPos + 1) > 0 then do
      out["error"] = self~sqlParseFailure("LIMIT accepts only offset,count")
      return out
    end
    offsetText = clause~left(commaPos - 1)~strip
    limitText = clause~substr(commaPos + 1)~strip
  end
  else do
    words = clause~space~makeArray(" ")
    if words~items = 1 then do
      limitText = words[1]
      offsetText = "0"
    end
    else if words~items = 3 then do
      if words[2]~translate \= "OFFSET" then do
        out["error"] = self~sqlParseFailure("LIMIT syntax is LIMIT count [OFFSET offset]")
        return out
      end
      limitText = words[1]
      offsetText = words[3]
    end
    else do
      out["error"] = self~sqlParseFailure("LIMIT syntax is LIMIT count [OFFSET offset]")
      return out
    end
  end

  if \datatype(limitText, "W") | \datatype(offsetText, "W") then do
    out["error"] = self~sqlParseFailure("LIMIT and OFFSET require non-negative integers")
    return out
  end
  if limitText < 0 | offsetText < 0 then do
    out["error"] = self~sqlParseFailure("LIMIT and OFFSET require non-negative integers")
    return out
  end

  out["sql"] = base
  out["limit"] = limitText
  out["offset"] = offsetText
  return out

::method applyLimitOffset private
  use arg rs, limit, offset = 0
  if limit == .nil then return rs
  selected = .array~new
  first = offset + 1
  if first > rs~rows~items then do
    rs~rows = selected
    rs~affectedRows = 0
    return rs
  end
  last = first + limit - 1
  if last > rs~rows~items then last = rs~rows~items
  if limit > 0 then do i = first to last
    selected~append(rs~rows[i])
  end
  rs~rows = selected
  rs~affectedRows = selected~items
  return rs

::method cteOutputShape private
  use arg selectText
  out = .table~new
  out["names"] = .array~new
  out["sourceNames"] = .array~new
  fromPos = self~findTopLevelKeyword(selectText, " FROM ")
  if fromPos = 0 then return .nil
  projection = selectText~substr(8, fromPos - 8)~strip
  if projection~translate~startsWith("DISTINCT ") then projection = projection~substr(10)~strip
  if projection = "*" then return .nil

  do item over self~splitList(projection)
    spec = self~parseProjectionSpec(item)
    if spec == .nil then return .nil
    sourceName = spec["alias"]
    if sourceName = "" then sourceName = spec["expression"]~strip
    outputName = spec["alias"]
    if outputName = "" then do
      outputName = spec["expression"]~strip
      dot = outputName~lastPos(".")
      if dot > 0 & outputName~pos("(") = 0 & outputName~pos(" ") = 0 then outputName = outputName~substr(dot + 1)
    end
    out["sourceNames"]~append(sourceName)
    out["names"]~append(outputName)
  end
  return out

::method materializeCTEResult private
  use arg cteName, bodyText, rs
  shape = self~cteOutputShape(bodyText)
  if shape == .nil then return .nil
  names = shape["names"]
  sourceNames = shape["sourceNames"]
  rows = .array~new
  do raw over rs~rows
    vals = .table~new
    do i = 1 to names~items
      vals[names[i]] = raw[sourceNames[i]]
    end
    rows~append(.DatabaseRow~new(vals))
  end
  return .SQLMaterializedTable~new(cteName, names, rows)

::method executeCTEQuery private
  use arg text
  if self~caselessTexts == .true | self~enforceLengths == .true then do      /* dev22: so the columns of its names keep their kind */
    rs = self~askGeneral(text)
    if rs \== .nil then return rs
  end
  after = text~substr(6)~strip
  overlay = .SQLCTEEngineOverlay~new(self~engine)
  child = .NoSQLServerSQL~new(overlay)
  child~caselessTexts = self~caselessTexts; child~enforceLengths = self~enforceLengths      /* dev22 */
  cteCount = 0

  do forever
    asPos = self~findTopLevelKeyword(after, " AS ")
    if asPos = 0 then return self~sqlParseFailure("WITH requires CTE name and AS")
    cteName = after~left(asPos - 1)~strip
    if cteName = "" | cteName~words \= 1 then return self~sqlParseFailure("WITH currently requires simple CTE names")
    if cteName~pos("(") > 0 then return self~sqlUnsupported("WITH column-name lists are not implemented")

    tail = after~substr(asPos + 4)~strip
    if tail~left(1) \= "(" then return self~sqlParseFailure("WITH CTE AS requires a parenthesized query")
    close = self~matchingParen(tail, 1)
    if close = 0 then return self~sqlParseFailure("WITH CTE body is missing ')'")

    body = tail~substr(2, close - 2)~strip
    if \body~translate~startsWith("SELECT ") then return self~sqlUnsupported("WITH CTE body currently requires SELECT")
    bodyRs = child~execute(body)
    if bodyRs~status \= .Error~SUCCESS then return bodyRs

    table = self~materializeCTEResult(cteName, body, bodyRs)
    if table == .nil then return self~sqlUnsupported("WITH CTE requires explicit named/projectable SELECT columns")
    if overlay~cteTables[cteName~translate] \== .nil then return self~sqlParseFailure("Duplicate CTE name: " || cteName)
    overlay~registerCTE(cteName, table)
    cteCount += 1

    remainder = tail~substr(close + 1)~strip
    if remainder = "" then return self~sqlParseFailure("WITH requires an outer query")
    if remainder~left(1) = "," then do
      after = remainder~substr(2)~strip
      iterate
    end

    outerRs = child~execute(remainder)
    if outerRs~status = .Error~SUCCESS then do
      if cteCount > 1 then outerRs~accessPath = "MULTI_CTE_" || outerRs~accessPath
      else outerRs~accessPath = "CTE_" || outerRs~accessPath
    end
    return outerRs
  end

::method executeRecursiveCTE private
  use arg text
  prefix = "WITH RECURSIVE "
  after = text~substr(prefix~length + 1)~strip
  asPos = self~findTopLevelKeyword(after, " AS ")
  if asPos = 0 then return self~sqlParseFailure("WITH RECURSIVE requires CTE name and AS")
  cteName = after~left(asPos - 1)~strip
  if cteName = "" | cteName~words \= 1 then return self~sqlParseFailure("WITH RECURSIVE requires one simple CTE name")
  tail = after~substr(asPos + 4)~strip
  if tail~left(1) \= "(" then return self~sqlParseFailure("WITH RECURSIVE AS requires parenthesized CTE body")
  close = self~matchingParen(tail, 1)
  if close = 0 then return self~sqlParseFailure("WITH RECURSIVE CTE body is missing ')'")
  body = tail~substr(2, close - 2)~strip
  outer = tail~substr(close + 1)~strip
  if outer~translate~startsWith("SEARCH ") | outer~translate~startsWith("CYCLE ") then return self~sqlUnsupported("Recursive CTE SEARCH/CYCLE clauses are not implemented")
  unionPos = self~findTopLevelKeyword(body, " UNION ALL ")
  if unionPos = 0 then return self~sqlUnsupported("Recursive CTE requires anchor UNION ALL recursive term")
  anchorText = body~left(unionPos - 1)~strip
  recursiveText = body~substr(unionPos + 11)~strip
  anchorRs = self~executeSelect(anchorText)
  if anchorRs~status \= .Error~SUCCESS then return anchorRs
  names = self~selectOutputNames(anchorText)
  if names == .nil then return self~sqlUnsupported("Recursive CTE anchor '*' projection is not implemented")
  parse = self~parseRecursiveTerm(recursiveText, cteName, names)
  if parse["error"] \== .nil then return parse["error"]
  sourceObj = self~engine~table(parse["sourceTable"])
  if sourceObj == .nil then return self~sqlFailure("Table not found: " || parse["sourceTable"])
  cteDef = .SQLSyntheticDefinition~new(cteName, names)
  entries = .array~new
  sourceEntry = .table~new; sourceEntry["definition"] = sourceObj~definition; sourceEntry["alias"] = parse["sourceAlias"]; entries~append(sourceEntry)
  cteEntry = .table~new; cteEntry["definition"] = cteDef; cteEntry["alias"] = parse["cteAlias"]; entries~append(cteEntry)
  relation = .SQLAliasRelationDefinition~new(entries)
  onPredicate = .SQLPredicateParser~new~parse(parse["onText"])
  allRows = .array~new; delta = .array~new
  do row over anchorRs~rows; allRows~append(row~copy); delta~append(row~copy); end
  sourceRows = sourceObj~readRows
  iterations = 0
  do while delta~items > 0
    iterations += 1
    if iterations > 64 then return self~sqlFailure("Recursive CTE exceeded 64 iterations; possible cycle")
    nextDelta = .array~new
    do prior over delta
      do raw over sourceRows
        values = .table~new
        do col over sourceObj~definition~columns; values[parse["sourceAlias"] || "." || col~name] = raw[col~name]; end
        do i = 1 to names~items; values[parse["cteAlias"] || "." || names[i]] = prior[names[i]]; end
        combined = .DatabaseRow~new(values)
        if onPredicate~evaluate(combined, relation) == .true then do
          if parse["whereText"] \= "" then do
            whereOk = self~evaluateRecursiveWhere(parse["whereText"], combined, relation)
            if whereOk == .nil then return self~sqlUnsupported("Recursive CTE WHERE expression is not implemented")
            if \whereOk then iterate
          end
          projected = self~projectRecursiveRow(parse["projection"], names, combined, relation)
          if projected == .nil then return self~sqlUnsupported("Recursive CTE projection expression is not implemented")
          nextDelta~append(projected); allRows~append(projected)
        end
      end
    end
    delta = nextDelta
  end
  return self~executeRecursiveOuter(outer, cteName, allRows)

::method parseRecursiveTerm private
  use arg text, cteName, names
  out = .table~new; out["error"] = .nil
  fromPos = self~findTopLevelKeyword(text, " FROM ")
  if fromPos = 0 then do; out["error"] = self~sqlParseFailure("Recursive term requires FROM"); return out; end
  projection = text~substr(8, fromPos - 8)~strip
  rest = self~normalizeInnerJoinSyntax(text~substr(fromPos + 6)~strip)
  joinPos = rest~translate~pos(" JOIN ")
  if joinPos = 0 then do; out["error"] = self~sqlUnsupported("Recursive term requires JOIN back to the CTE"); return out; end
  sourceRef = self~parseTableRef(rest~left(joinPos - 1)~strip)
  afterJoin = rest~substr(joinPos + 6)~strip; onPos = afterJoin~translate~pos(" ON ")
  if sourceRef == .nil | onPos = 0 then do; out["error"] = self~sqlParseFailure("Invalid recursive JOIN"); return out; end
  cteRef = self~parseTableRef(afterJoin~left(onPos - 1)~strip)
  if cteRef == .nil | \cteRef["table"]~caselessEquals(cteName) then do; out["error"] = self~sqlUnsupported("Recursive JOIN must reference the declared CTE"); return out; end
  recursiveSpecs = self~splitList(projection)
  if recursiveSpecs~items \= names~items then do; out["error"] = self~sqlParseFailure("Recursive CTE terms must project the same number of columns"); return out; end
  onAndWhere = afterJoin~substr(onPos + 4)~strip
  wherePos = self~findTopLevelKeyword(onAndWhere, " WHERE ")
  if wherePos > 0 then do
    out["onText"] = onAndWhere~left(wherePos - 1)~strip
    out["whereText"] = onAndWhere~substr(wherePos + 7)~strip
  end
  else do
    out["onText"] = onAndWhere
    out["whereText"] = ""
  end
  out["projection"] = projection
  out["sourceTable"] = sourceRef["table"]
  out["sourceAlias"] = sourceRef["alias"]
  out["cteAlias"] = cteRef["alias"]
  return out

::method evaluateRecursiveWhere private
  use arg whereText, row, relation
  signal on syntax name predicateFailure
  predicate = .SQLPredicateParser~new~parse(whereText)
  signal off syntax
  return predicate~evaluate(row, relation) == .true

predicateFailure:
  signal off syntax
  return .nil

::method projectRecursiveRow private
  use arg projection, names, sourceRow, relation
  specs = self~splitList(projection); values = .table~new
  do i = 1 to specs~items
    expression = specs[i]~strip
    asPos = self~findTopLevelKeyword(expression, " AS ")
    if asPos > 0 then expression = expression~left(asPos - 1)~strip
    evaluated = self~evaluateProjectionExpression(expression, sourceRow, relation)
    if \evaluated["ok"] then return .nil
    values[names[i]] = evaluated["value"]
  end
  return .DatabaseRow~new(values)

::method executeRecursiveOuter private
  use arg outer, cteName, rows
  fromPos = self~findTopLevelKeyword(outer, " FROM ")
  if fromPos = 0 then return self~sqlParseFailure("Recursive CTE outer SELECT requires FROM")
  projection = outer~substr(8, fromPos - 8)~strip; rest = outer~substr(fromPos + 6)~strip; orderBy = ""
  orderPos = self~findTopLevelKeyword(rest, " ORDER BY ")
  if orderPos > 0 then do; orderBy = rest~substr(orderPos + 10)~strip; rest = rest~left(orderPos - 1)~strip; end
  ref = self~parseTableRef(rest)
  if ref == .nil | \ref["table"]~caselessEquals(cteName) then return self~sqlUnsupported("Recursive CTE outer SELECT must read the recursive CTE")
  rs = .DatabaseResult~new(.DatabaseOperationType~SELECT)
  rs~rows = rows
  rs~affectedRows = rows~items
  rs~rowsScanned = rows~items
  rs~accessPath = "RECURSIVE_CTE_ITERATION"
  if projection \= "*" then do
    names = .array~new
    if rows~items > 0 then do key over rows[1]~values~allIndexes
      names~append(key)
    end
    definition = .SQLSyntheticDefinition~new(cteName, names)
    entries = .array~new
    entry = .table~new; entry["definition"] = definition; entry["alias"] = ref["alias"]; entries~append(entry)
    relation = .SQLAliasRelationDefinition~new(entries)
    qualifiedRows = .array~new
    do rawRow over rs~rows
      qualifiedRows~append(self~qualifiedAliasRow(entry, rawRow))
    end
    rs~rows = qualifiedRows
    rs = self~applyProjection(rs, projection, relation)
    if rs~status \= .Error~SUCCESS then return rs
  end
  return self~applyOrderBy(rs, orderBy)

::method hasTopLevelUnion private
  use arg text
  parts = self~splitTopLevelUnion(text)
  return parts~items > 1

::method hasTopLevelSetOperation private
  use arg text
  if self~findTopLevelKeyword(text, " INTERSECT ") > 0 then return .true
  if self~findTopLevelKeyword(text, " EXCEPT ") > 0 then return .true
  return .false

::method executeSetSelect private
  use arg text
  rs = self~askGeneral(text)                 /* dev22: two of them in one query were read from the wrong end */
  if rs \== .nil then return rs
  op = ""
  pos = self~findTopLevelKeyword(text, " INTERSECT ")
  if pos > 0 then op = "INTERSECT"
  else do
    pos = self~findTopLevelKeyword(text, " EXCEPT ")
    if pos > 0 then op = "EXCEPT"
  end
  if op = "" then return self~executeSelect(text)

  leftText = text~left(pos - 1)~strip
  rightText = text~substr(pos + op~length + 2)~strip

  corresponding = .false
  byNames = .nil
  if rightText~translate~startsWith("CORRESPONDING") then do
    corresponding = .true
    tail = rightText~substr(14)~strip
    if tail~translate~startsWith("BY ") then do
      tail = tail~substr(4)~strip
      if tail~left(1) \= "(" then return self~sqlParseFailure(op || " CORRESPONDING BY requires '(column,...)'")
      close = self~matchingParen(tail, 1)
      if close = 0 then return self~sqlParseFailure(op || " CORRESPONDING BY has unmatched '('")
      byText = tail~substr(2, close - 2)~strip
      if byText = "" then return self~sqlParseFailure(op || " CORRESPONDING BY requires at least one column")
      byNames = .array~new
      seenBy = .table~new
      do item over self~splitList(byText)
        name = item~strip
        if name = "" then return self~sqlParseFailure(op || " CORRESPONDING BY contains an empty column")
        if name~pos(".") > 0 | name~pos("(") > 0 | name~pos(" ") > 0 then ,
          return self~sqlUnsupported(op || " CORRESPONDING BY currently requires output column names")
        key = name~translate
        if seenBy[key] \== .nil then return self~sqlParseFailure(op || " CORRESPONDING BY repeats column: " || name)
        seenBy[key] = .true
        byNames~append(name)
      end
      rightText = tail~substr(close + 1)~strip
    end
    else rightText = tail
  end

  finalOrder = ""
  orderPos = self~findTopLevelKeyword(rightText, " ORDER BY ")
  if orderPos > 0 then do
    finalOrder = rightText~substr(orderPos + 10)~strip
    rightText = rightText~left(orderPos - 1)~strip
  end

  leftRs = self~executeSelect(leftText)
  if leftRs~status \= .Error~SUCCESS then return leftRs
  rightRs = self~executeSelect(rightText)
  if rightRs~status \= .Error~SUCCESS then return rightRs

  leftNames = self~selectOutputNames(leftText)
  rightNames = self~selectOutputNames(rightText)
  if leftNames == .nil | rightNames == .nil then return self~sqlUnsupported(op || " with '*' projection is not implemented")

  outputNames = .array~new
  if corresponding then do
    leftLookup = .table~new
    rightLookup = .table~new
    do n over leftNames; leftLookup[n~translate] = n; end
    do n over rightNames; rightLookup[n~translate] = n; end

    if byNames \== .nil then do
      do requested over byNames
        key = requested~translate
        if leftLookup[key] == .nil then return self~sqlParseFailure(op || " CORRESPONDING BY column is absent from left branch: " || requested)
        if rightLookup[key] == .nil then return self~sqlParseFailure(op || " CORRESPONDING BY column is absent from right branch: " || requested)
        outputNames~append(leftLookup[key])
      end
    end
    else do
      do ln over leftNames
        if rightLookup[ln~translate] \== .nil then outputNames~append(ln)
      end
      if outputNames~items = 0 then return self~sqlParseFailure(op || " CORRESPONDING requires at least one common output column")
    end
  end
  else do
    if leftNames~items \= rightNames~items then return self~sqlParseFailure(op || " branches must project the same number of columns")
    do n over leftNames; outputNames~append(n); end
  end

  rightSet = .table~new
  do row over rightRs~rows
    vals = .table~new
    if corresponding then do
      rightLookup = .table~new
      do n over rightNames; rightLookup[n~translate] = n; end
      do name over outputNames
        sourceName = rightLookup[name~translate]
        vals[name] = row[sourceName]
      end
    end
    else do
      do i = 1 to outputNames~items
        vals[outputNames[i]] = row[rightNames[i]]
      end
    end
    normalized = .DatabaseRow~new(vals)
    rightSet[self~rowSignature(normalized)] = .true
  end

  out = .array~new
  emitted = .table~new
  do row over leftRs~rows
    vals = .table~new
    do name over outputNames
      vals[name] = row[name]
    end
    normalized = .DatabaseRow~new(vals)
    sig = self~rowSignature(normalized)
    include = .false
    if op = "INTERSECT" then include = (rightSet[sig] \== .nil)
    else include = (rightSet[sig] == .nil)
    if include & emitted[sig] == .nil then do
      emitted[sig] = .true
      out~append(normalized)
    end
  end

  rs = .DatabaseResult~new(.DatabaseOperationType~SELECT)
  rs~rows = out
  rs~affectedRows = out~items
  rs~rowsScanned = leftRs~rowsScanned + rightRs~rowsScanned
  rs~accessPath = "SET_" || op
  if corresponding then rs~accessPath ||= "_CORRESPONDING"

  if finalOrder \= "" then do
    words = finalOrder~space~makeArray(" ")
    if words~items >= 1 then do
      if words[1]~datatype("W") then do
        ord = words[1]
        if ord >= 1 & ord <= outputNames~items then do
          replacement = outputNames[ord]
          if words~items > 1 then replacement ||= " " || words[2]
          finalOrder = replacement
        end
      end
    end
  end
  return self~applyOrderBy(rs, finalOrder)

::method executeUnionCorrespondingSelect private
  use arg text
  unionPos = self~findTopLevelKeyword(text, " UNION CORRESPONDING ")
  if unionPos = 0 then return self~sqlParseFailure("UNION CORRESPONDING boundary not found")

  leftText = text~left(unionPos - 1)~strip
  rightText = text~substr(unionPos + 21)~strip
  finalOrder = ""
  orderPos = self~findTopLevelKeyword(rightText, " ORDER BY ")
  if orderPos > 0 then do
    finalOrder = rightText~substr(orderPos + 10)~strip
    rightText = rightText~left(orderPos - 1)~strip
  end

  leftRs = self~executeSelect(leftText)
  if leftRs~status \= .Error~SUCCESS then return leftRs
  rightRs = self~executeSelect(rightText)
  if rightRs~status \= .Error~SUCCESS then return rightRs

  leftNames = self~selectOutputNames(leftText)
  rightNames = self~selectOutputNames(rightText)
  if leftNames == .nil | rightNames == .nil then return self~sqlUnsupported("UNION CORRESPONDING with '*' projection is not implemented")

  common = .array~new
  rightLookup = .table~new
  do rn over rightNames
    rightLookup[rn~translate] = rn
  end
  do ln over leftNames
    if rightLookup[ln~translate] \== .nil then common~append(ln)
  end
  if common~items = 0 then return self~sqlParseFailure("UNION CORRESPONDING requires at least one common output column")

  outRows = .array~new
  seen = .table~new
  do side = 1 to 2
    if side = 1 then do
      rs = leftRs
      names = leftNames
    end
    else do
      rs = rightRs
      names = rightNames
    end
    lookup = .table~new
    do n over names
      lookup[n~translate] = n
    end
    do row over rs~rows
      values = .table~new
      do name over common
        sourceName = lookup[name~translate]
        values[name] = row[sourceName]
      end
      normalized = .DatabaseRow~new(values)
      sig = self~rowSignature(normalized)
      if seen[sig] \== .nil then iterate
      seen[sig] = .true
      outRows~append(normalized)
    end
  end

  rs = .DatabaseResult~new(.DatabaseOperationType~SELECT)
  rs~rows = outRows
  rs~affectedRows = outRows~items
  rs~rowsScanned = leftRs~rowsScanned + rightRs~rowsScanned
  rs~accessPath = "UNION_CORRESPONDING"
  return self~applyOrderBy(rs, finalOrder)

::method executeUnionSelect private
  use arg text
  rs = self~askGeneral(text)                 /* dev22: UNION ALL lost equal rows, and 1 and 1.00 were two */
  if rs \== .nil then return rs
  if self~findTopLevelKeyword(text, " UNION CORRESPONDING ") > 0 then return self~executeUnionCorrespondingSelect(text)
  parts = self~splitTopLevelUnion(text)
  if parts~items < 2 then return self~executeSelect(text)
  finalOrder = ""
  last = parts[parts~items]
  pos = self~findTopLevelKeyword(last, " ORDER BY ")
  if pos > 0 then do
    finalOrder = last~substr(pos + 10)~strip
    parts[parts~items] = last~left(pos - 1)~strip
  end
  outRows = .array~new
  seen = .table~new
  totalScanned = 0
  firstNames = .nil
  normalizeByOrdinal = .true
  do part over parts
    branchText = part~strip
    rs = self~executeSelect(branchText)
    if rs~status \= .Error~SUCCESS then return rs
    totalScanned += rs~rowsScanned
    branchNames = self~selectOutputNames(branchText)
    if branchNames == .nil then normalizeByOrdinal = .false
    else if firstNames == .nil then firstNames = branchNames
    else if branchNames~items \= firstNames~items then return self~sqlParseFailure("UNION branches must project the same number of columns")
    do row over rs~rows
      normalizedRow = row
      if normalizeByOrdinal & firstNames \== .nil & branchNames \== .nil then do
        values = .table~new
        do i = 1 to firstNames~items
          values[firstNames[i]] = row[branchNames[i]]
        end
        normalizedRow = .DatabaseRow~new(values)
      end
      sig = self~rowSignature(normalizedRow)
      if seen[sig] \== .nil then iterate
      seen[sig] = .true
      outRows~append(normalizedRow)
    end
  end
  resultSet = .DatabaseResult~new(.DatabaseOperationType~SELECT)
  resultSet~rows = outRows
  resultSet~affectedRows = outRows~items
  resultSet~rowsScanned = totalScanned
  resultSet~accessPath = "UNION_DISTINCT"
  return self~applyOrderBy(resultSet, finalOrder)


::method selectOutputNames private
  use arg selectText
  fromPos = self~findTopLevelKeyword(selectText, " FROM ")
  if fromPos = 0 then return .nil
  projection = selectText~substr(8, fromPos - 8)~strip
  if projection~translate~startsWith("DISTINCT ") then projection = projection~substr(10)~strip
  if projection = "*" then return .nil
  names = .array~new
  do item over self~splitList(projection)
    spec = self~parseProjectionSpec(item)
    if spec == .nil then return .nil
    name = spec["alias"]
    if name = "" then name = spec["expression"]~strip
    names~append(name)
  end
  return names

::method maskQuoted private
  /* Same length, quoted content blanked: keyword searches on this
     cannot see inside literals/identifiers. (dev7) */
  use arg text
  out=.MutableBuffer~new; quote=""; i=1
  do while i<=text~length
    ch=text~substr(i,1)
    if quote \= "" then do
      out~append(" ")
      if ch=quote then do
        if i<text~length & text~substr(i+1,1)=quote then do; out~append(" "); i+=1; end
        else quote=""
      end
    end
    else do
      out~append(ch)
      if ch="'" | ch='"' then quote=ch
    end
    i+=1
  end
  return out~string

::method lhsStartBefore private
  /* Start position of the single value expression ending at endPos in
     work: a column/literal token, a quoted literal, or a function call.
     Used only where a whole IN predicate must be replaced (empty
     subquery, row-value IN); scalar IN otherwise keeps its operand. */
  use arg work, endPos
  masked = self~maskQuoted(work)
  ch = work~substr(endPos, 1)
  if ch = ")" then do
    depth = 0
    i = endPos
    do while i >= 1
      c = masked~substr(i, 1)
      if c = ")" then depth += 1
      else if c = "(" then do
        depth -= 1
        if depth = 0 then leave
      end
      i -= 1
    end
    if i < 1 then return 1
    j = i - 1
    do while j >= 1
      c = work~substr(j, 1)
      if datatype(c, "A") | c = "_" | c = "." then j -= 1
      else leave
    end
    return j + 1
  end
  if ch = "'" | ch = '"' then do
    i = endPos - 1
    do while i >= 1
      if work~substr(i, 1) = ch then do
        if i > 1 & work~substr(i - 1, 1) = ch then i -= 2
        else leave
      end
      else i -= 1
    end
    if i < 1 then return 1
    return i
  end
  i = endPos
  do while i >= 1
    c = work~substr(i, 1)
    if c = " " | c = "(" | c = "," | c = "09"x then leave
    i -= 1
  end
  return i + 1

::method expandSetSubqueryPredicates private
  use arg predicateText
  out = .table~new
  out["error"] = .nil
  work = predicateText

  /* dev8: IN / NOT IN subqueries.  Only the "(SELECT ...)" part is
     replaced, by the literal list it returns, NULLs included:
     x IN (SELECT ...) becomes x IN (1, NULL, 'a') and the predicate
     parser's SQLInPredicate applies three-valued logic.  Everything
     around it -- a leading NOT (NOT x IN (...)), NOT (x IN (...)),
     parentheses, AND/OR -- stays exactly where it was, so negation
     can never be absorbed into the left operand.  The old expansion
     rewrote NOT x IN (1, 2) as (NOT x = 1 OR NOT x = 2), which is
     true for every row; DELETE with it deleted the whole table.
     IN lists are left for the parser. */
  searchFrom = 1
  do forever
    upper = self~maskQuoted(work)~translate
    inPos = 0
    openPos = 0
    scan = searchFrom
    do forever
      cand = upper~pos(" IN", scan)
      if cand = 0 then leave
      after = cand + 3
      if after <= upper~length then do
        nxt = upper~substr(after, 1)
        if nxt = " " | nxt = "(" | nxt = "09"x then do
          j = after
          do while j <= upper~length & (upper~substr(j, 1) = " " | upper~substr(j, 1) = "09"x)
            j += 1
          end
          if j <= upper~length & upper~substr(j, 1) = "(" then do
            inPos = cand + 1
            openPos = j
            leave
          end
        end
      end
      scan = cand + 3
    end
    if inPos = 0 then leave
    closePos = self~matchingParen(work, openPos)
    if closePos = 0 then do
      out["error"] = self~sqlParseFailure("IN subquery has unmatched '('")
      return out
    end
    subText = work~substr(openPos + 1, closePos - openPos - 1)~strip
    if \subText~translate~startsWith("SELECT ") & subText~translate \= "SELECT" then do
      searchFrom = openPos + 1
      iterate
    end
    /* Immediate NOT IN (x NOT IN (...)) versus leading NOT (NOT x IN):
       only the word directly before IN negates the IN itself. */
    prefixRaw = work~left(inPos - 1)
    prefix = prefixRaw~strip
    prefixEnd = prefixRaw~length
    do while prefixEnd > 0 & work~substr(prefixEnd, 1) = " "
      prefixEnd -= 1
    end
    negate = .false
    lhsEnd = prefixEnd
    if prefix~translate~right(4) = " NOT" | prefix~translate = "NOT" then do
      negate = .true
      lhsEnd = prefixEnd - 3
      do while lhsEnd > 0 & work~substr(lhsEnd, 1) = " "
        lhsEnd -= 1
      end
    end
    if lhsEnd <= 0 then do
      out["error"] = self~sqlParseFailure("IN requires a left expression")
      return out
    end
    lhsStart = self~lhsStartBefore(work, lhsEnd)
    lhs = work~substr(lhsStart, lhsEnd - lhsStart + 1)
    /* Row-value IN: (a, b) [NOT] IN (SELECT x, y ...) */
    isTuple = .false
    if lhs~left(1) = "(" & lhs~right(1) = ")" then do
      tupleText = lhs~substr(2, lhs~length - 2)
      if self~splitList(tupleText)~items >= 2 then isTuple = .true
    end
    subRs = self~executeSelect(subText)
    if subRs~status \= .Error~SUCCESS then do; out["error"] = subRs; return out; end
    names = self~selectOutputNames(subText)
    if isTuple then do
      leftItems = self~splitList(tupleText)
      if names == .nil then do
        out["error"] = self~sqlUnsupported("Row-value IN subquery requires explicit projection")
        return out
      end
      if names~items \= leftItems~items then do
        out["error"] = self~sqlParseFailure("Row-value IN arity does not match subquery projection")
        return out
      end
      replacement = ""
      do row over subRs~rows
        term = ""
        do i = 1 to leftItems~items
          piece = leftItems[i]~strip || " = " || self~sqlLiteralForDynamicValue(row[names[i]])
          if term = "" then term = piece
          else term ||= " AND " || piece
        end
        if replacement = "" then replacement = "(" || term || ")"
        else replacement ||= " OR (" || term || ")"
      end
      if replacement = "" then replacement = "1 = 0"
      if negate then replacement = "NOT (" || replacement || ")"
      work = work~left(lhsStart - 1) || "(" || replacement || ")" || work~substr(closePos + 1)
      searchFrom = lhsStart
      iterate
    end
    if names \== .nil & names~items \= 1 then do
      out["error"] = self~sqlParseFailure("IN subquery must project one column")
      return out
    end
    literals = ""
    do row over subRs~rows
      if names \== .nil then value = row[names[1]]
      else do
        keys = row~values~allIndexes
        if keys~items \= 1 then do
          out["error"] = self~sqlUnsupported("IN subquery must project one column")
          return out
        end
        value = row[keys[1]]
      end
      literal = self~sqlLiteralForDynamicValue(value)
      if literals = "" then literals = literal
      else literals ||= ", " || literal
    end
    if literals = "" then do
      /* Empty set: IN is FALSE, NOT IN is TRUE, even for a NULL left
         operand.  Replace the whole predicate, keeping any leading
         NOT or parenthesis in front of it. */
      if negate then replacement = "(1 = 1)"
      else replacement = "(1 = 0)"
      work = work~left(lhsStart - 1) || replacement || work~substr(closePos + 1)
    end
    else work = work~left(openPos - 1) || "(" || literals || ")" || work~substr(closePos + 1)
    searchFrom = openPos + 1
  end

  -- Quantified comparisons: lhs OP ALL/ANY/SOME (SELECT one_col ...)
  do forever
    upper = self~maskQuoted(work)~translate
    quant = ""
    qPos = upper~pos(" ALL (")
    if qPos > 0 then quant = "ALL"
    anyPos = upper~pos(" ANY (")
    if anyPos > 0 then do
      if qPos = 0 | anyPos < qPos then do; qPos = anyPos; quant = "ANY"; end
    end
    somePos = upper~pos(" SOME (")
    if somePos > 0 then do
      if qPos = 0 | somePos < qPos then do; qPos = somePos; quant = "SOME"; end
    end
    if qPos = 0 then leave

    prefix = work~left(qPos - 1)~strip
    operator = ""
    lhs = ""
    do op over ">= <= <> != = > <"~makeArray(" ")
      if prefix~right(op~length) = op then do
        operator = op
        lhs = prefix~left(prefix~length - op~length)~strip
        leave
      end
    end
    if operator = "" | lhs = "" then do
      out["error"] = self~sqlParseFailure("Quantified comparison requires left expression and comparison operator")
      return out
    end
    -- Current quantified surface deliberately accepts a single predicate term on the left.
    -- Compound predicates after the quantified expression remain intact.
    -- dev8: a leading NOT or '(' belongs to the predicate, not the
    -- operand; it stays in front of the replacement.
    core = lhs
    do forever
      if core~left(1) = "(" then core = core~substr(2)~strip
      else if core~translate~startsWith("NOT ") then core = core~substr(5)~strip
      else leave
    end
    if core = "" | core~pos(" ") > 0 | self~maskQuoted(core)~translate~pos(" AND ") > 0 | self~maskQuoted(core)~translate~pos(" OR ") > 0 | ,
       self~maskQuoted(core)~translate~pos(" NOT ") > 0 then do
      out["error"] = self~sqlUnsupported("Quantified comparison inside a compound left expression is not implemented")
      return out
    end
    lhsStart = qPos - operator~length - core~length
    do while lhsStart > 1
      prevCh = work~substr(lhsStart - 1, 1)
      if prevCh = " " | prevCh = "(" then leave
      lhsStart -= 1
    end
    lhs = core
    openPos = work~pos("(", qPos)
    closePos = self~matchingParen(work, openPos)
    if closePos = 0 then do
      out["error"] = self~sqlParseFailure("Quantified subquery has unmatched '('")
      return out
    end
    subText = work~substr(openPos + 1, closePos - openPos - 1)~strip
    if \subText~translate~startsWith("SELECT ") then do
      out["error"] = self~sqlUnsupported("Quantified comparison requires SELECT subquery")
      return out
    end
    subRs = self~executeSelect(subText)
    if subRs~status \= .Error~SUCCESS then do
      out["error"] = subRs
      return out
    end
    names = self~selectOutputNames(subText)
    if names == .nil | names~items \= 1 then do
      out["error"] = self~sqlParseFailure("Quantified subquery must project one column")
      return out
    end
    replacement = ""
    glue = " OR "
    if quant = "ALL" then glue = " AND "
    do row over subRs~rows
      literal = self~sqlLiteralForDynamicValue(row[names[1]])
      piece = lhs || " " || operator || " " || literal
      if replacement = "" then replacement = piece
      else replacement ||= glue || piece
    end
    if replacement = "" then do
      if quant = "ALL" then replacement = "1 = 1"
      else replacement = "1 = 0"
    end
    work = work~left(lhsStart - 1) || "(" || replacement || ")" || work~substr(closePos + 1)
  end

  out["text"] = work
  return out

::method executeExistsSubquerySelect private
  use arg projection, tableRefText, predicateText, orderBy, distinct
  trimmed = predicateText~strip
  upper = trimmed~translate
  negate = .false
  if upper~startsWith("NOT EXISTS (") then do
    negate = .true
    openPos = trimmed~pos("(")
  end
  else if upper~startsWith("EXISTS (") then openPos = trimmed~pos("(")
  else return .nil
  closePos = self~matchingParen(trimmed, openPos)
  if closePos = 0 then return self~sqlParseFailure("EXISTS subquery has unmatched '('")
  if trimmed~substr(closePos + 1)~strip \= "" then return self~sqlUnsupported("Compound EXISTS predicates are not implemented")
  subText = trimmed~substr(openPos + 1, closePos - openPos - 1)~strip
  if \subText~translate~startsWith("SELECT ") then return self~sqlParseFailure("EXISTS requires SELECT subquery")
  ref = self~parseTableRef(tableRefText)
  if ref == .nil then return self~sqlFailure("Invalid table reference")
  t = self~engine~table(ref["table"])
  if t == .nil then return self~sqlFailure("Table not found: " || ref["table"])
  relation = .SQLRelationDefinition~new(t~definition, ref["alias"])
  base = self~engine~selectAll(ref["table"])
  if base~status \= .Error~SUCCESS then return base
  filtered = .array~new
  do outerRow over base~rows
    boundText = self~bindOuterReferences(subText, outerRow, relation)
    subRs = self~executeSelect(boundText)
    if subRs~status \= .Error~SUCCESS then return subRs
    exists = (subRs~rows~items > 0)
    keep = exists
    if negate then keep = \exists
    if keep then filtered~append(outerRow)
  end
  base~rows = filtered
  base~affectedRows = filtered~items
  if negate then base~accessPath = "NOT_EXISTS_CORRELATED"
  else base~accessPath = "EXISTS_CORRELATED"
  preOrder = self~resolvedOrderBy(orderBy, relation)
  if preOrder \== .nil then do
    base = self~applyOrderBy(base, preOrder)
    if base~status \= .Error~SUCCESS then return base
    orderBy = ""
  end
  base = self~applyProjection(base, projection, relation)
  if base~status \= .Error~SUCCESS then return base
  if distinct then base = self~applyDistinct(base)
  return self~applyOrderBy(base, orderBy)

::method executeInSubquerySelect private
  use arg projection, tableRefText, predicateText, orderBy, distinct
  u = self~maskQuoted(predicateText)~translate
  inPos = u~pos(" IN (")
  if inPos = 0 then inPos = u~pos(" IN(")
  if inPos = 0 then return .nil
  outerColumn = predicateText~left(inPos - 1)~strip
  if outerColumn = "" then return .nil
  /* dev8: only the plain "column IN (SELECT ...)" shape takes this
     fast path.  Lists, NOT IN, a leading NOT and compound predicates
     belong to the predicate parser, which applies 3VL. */
  if outerColumn~words \= 1 then return .nil
  openPos = predicateText~pos("(", inPos)
  closePos = self~matchingParen(predicateText, openPos)
  if closePos = 0 then return .nil
  if predicateText~substr(closePos + 1)~strip \= "" then return .nil
  subText = predicateText~substr(openPos + 1, closePos - openPos - 1)~strip
  if \subText~translate~startsWith("SELECT ") then return .nil
  subRs = self~executeSelect(subText)
  if subRs~status \= .Error~SUCCESS then return subRs
  allowed = .table~new
  do r over subRs~rows
    keys = r~values~allIndexes
    if keys~items \= 1 then return self~sqlUnsupported("IN subquery must project one column")
    v = r[keys[1]]
    if v \== .nil then allowed[v~string] = .true
  end
  ref = self~parseTableRef(tableRefText)
  if ref == .nil then return self~sqlFailure("Invalid table reference")
  t = self~engine~table(ref["table"])
  if t == .nil then return self~engine~selectAll(ref["table"])
  relation = .SQLRelationDefinition~new(t~definition, ref["alias"])
  resolved = relation~resolve(outerColumn)
  if resolved == .nil then return self~sqlFailure("Unknown or ambiguous WHERE column")
  base = self~engine~selectAll(ref["table"])
  if base~status \= .Error~SUCCESS then return base
  filtered = .array~new
  do r over base~rows
    v = r[resolved["sourceColumn"]]
    if v == .nil then iterate
    if allowed[v~string] \== .nil then filtered~append(r)
  end
  base~rows = filtered
  base~affectedRows = filtered~items
  base~accessPath = "IN_SUBQUERY_SCAN"
  base = self~applyProjection(base, projection, relation)
  if base~status \= .Error~SUCCESS then return base
  if distinct then base = self~applyDistinct(base)
  return self~applyOrderBy(base, orderBy)

::method splitTopLevelUnion private
  use arg text
  out = .array~new
  start = 1
  depth = 0
  quote = ""
  i = 1
  upper = text~translate
  do while i <= text~length
    ch = text~substr(i,1)
    if quote \= "" then do
      if ch = quote then do
        if i < text~length then do
          if text~substr(i+1,1) = quote then do; i += 2; iterate; end
        end
        quote = ""
      end
      i += 1
      iterate
    end
    if ch = "'" | ch = '"' then do; quote = ch; i += 1; iterate; end
    if ch = "(" then depth += 1
    else if ch = ")" then depth -= 1
    else if depth = 0 then do
      if upper~substr(i,7) = " UNION " then do
        out~append(text~substr(start, i-start)~strip)
        start = i + 7
        i = start
        iterate
      end
    end
    i += 1
  end
  out~append(text~substr(start)~strip)
  return out

::method findTopLevelKeyword private
  use arg text, keyword
  depth=0; quote=""; i=1; upper=text~translate; key=keyword~translate
  do while i <= text~length-key~length+1
    ch=text~substr(i,1)
    if quote \= "" then do
      if ch=quote then quote=""
      i+=1; iterate
    end
    if ch="'" | ch='"' then do; quote=ch; i+=1; iterate; end
    if ch="(" then depth+=1
    else if ch=")" then depth-=1
    if depth=0 then if upper~substr(i,key~length)=key then return i
    i+=1
  end
  return 0

::method executeCreateTable private
  use arg text
  rest = text~substr(14)~strip
  openPos = rest~pos("(")
  if openPos = 0 then return self~sqlFailure("CREATE TABLE requires column definitions")
  tableName = rest~left(openPos - 1)~strip
  if tableName = "" then return self~sqlFailure("CREATE TABLE requires table name")
  closePos = self~matchingParen(rest, openPos)
  if closePos = 0 then return self~sqlFailure("CREATE TABLE has unmatched '('")
  body = rest~substr(openPos + 1, closePos - openPos - 1)
  tail = rest~substr(closePos + 1)~strip

  columns = .array~new
  primaryKey = .array~new
  uniques = .array~new
  foreignKeys = .array~new
  tableChecks = .array~new
  do part over self~splitList(body)
    item = self~withoutConstraintName(part~strip)      /* dev23: CONSTRAINT name was a column of that name */
    upper = item~translate
    if upper~startsWith("FOREIGN KEY") then do         /* dev23: this was a column of the name FOREIGN */
      p = item~pos("("); if p = 0 then return self~sqlFailure("FOREIGN KEY requires column list"); q = self~matchingParen(item, p); if q = 0 then return self~sqlFailure("FOREIGN KEY has unmatched '('")
      names = self~trimmedList(item~substr(p + 1, q - p - 1)); if names~items \= 1 then return self~sqlUnsupported("A FOREIGN KEY of more than one column is not implemented")
      m = self~columnModifiers(item~substr(q + 1)); if m["fault"] \== .nil then return m["fault"]; if m["references"] == .nil then return self~sqlFailure("FOREIGN KEY requires REFERENCES"); x = m["references"]
      foreignKeys~append(.DatabaseForeignKeyDefinition~new(names[1], x[1], x[2], x[3], x[4])); iterate
    end
    if upper~startsWith("CHECK") & item~substr(6)~strip~left(1) == "(" then do
      m = self~columnModifiers(item); if m["fault"] \== .nil then return m["fault"]; tableChecks~appendAll(m["checks"]); iterate
    end
    if upper~startsWith("PRIMARY KEY") then do
      p = item~pos("(")
      if p = 0 then return self~sqlFailure("PRIMARY KEY requires column list")
      q = self~matchingParen(item, p)
      if q = 0 then return self~sqlFailure("PRIMARY KEY has unmatched '('")
      primaryKey = self~trimmedList(item~substr(p + 1, q - p - 1))
    end
    else if upper~startsWith("UNIQUE") then do
      p = item~pos("(")
      if p = 0 then return self~sqlFailure("UNIQUE requires column list")
      q = self~matchingParen(item, p)
      if q = 0 then return self~sqlFailure("UNIQUE has unmatched '('")
      uniques~append(self~trimmedList(item~substr(p + 1, q - p - 1)))
    end
    else do
      parse var item name rest; rest = rest~strip; if rest == "" then return self~sqlFailure("Column requires name and type")
      p = verify(rest || " ", " (", "M"); type = rest~left(p - 1)~translate; rest = rest~substr(p)~strip("L")      /* dev23: DECIMAL(7, 2) and VARCHAR (10) lost what stands in the parentheses */
      if rest~left(1) == "(" then do; q = self~matchingParen(rest, 1); if q = 0 then return self~sqlFailure("The type of" name "has unmatched '('"); type ||= rest~left(q)~changeStr(" ", ""); rest = rest~substr(q + 1); end
      typeParen = type~pos("(")
      /* dev15: the n of VARCHAR(n) and CHAR(n) is kept, and CHAR and CHARACTER are a text of a fixed length */
      declaredLength = .nil
      declaredScale = .nil
      if typeParen > 0 then do
        inner = type~substr(typeParen + 1)
        if inner~pos(")") > 0 then inner = inner~left(inner~pos(")") - 1)
        if inner~pos(",") > 0 then do
          declaredScale = inner~substr(inner~pos(",") + 1)~strip
          inner = inner~left(inner~pos(",") - 1)
        end
        inner = inner~strip
        if datatype(inner, "W") then if inner > 0 then declaredLength = inner + 0
        type = type~left(typeParen - 1)
      end
      fixedLength = .false
      if type = "CHAR" | type = "CHARACTER" then do
        fixedLength = .true
        type = "VARCHAR"
        if declaredLength == .nil then declaredLength = 1
      end
      /* dev17: DECIMAL(p,s) keeps p and s; DECIMAL(p) is DECIMAL(p,0); DECIMAL alone keeps any number, as before */
      declaredPrecision = .nil
      if type = "DECIMAL" & declaredLength \== .nil then do
        declaredPrecision = declaredLength
        if declaredScale == .nil then declaredScale = 0
        if \datatype(declaredScale, "W") then return self~sqlFailure("Invalid scale of DECIMAL for" name)
        declaredScale = declaredScale + 0
        if declaredScale < 0 | declaredScale > declaredPrecision then return self~sqlFailure("Invalid scale of DECIMAL for" name)
      end
      if type \= "VARCHAR" then declaredLength = .nil
      nullable = .true
      unique = .false
      pk = .false
      m = self~columnModifiers(rest, type); if m["fault"] \== .nil then return m["fault"]      /* dev23: word for word; the words of a DEFAULT or a CHECK are not those of the column */
      if m["NOT NULL"] then nullable = .false; unique = m["UNIQUE"]
      if m["PRIMARY KEY"] then do; pk = .true; nullable = .false; primaryKey~append(name); end
      x = m["references"]; if x \== .nil then foreignKeys~append(.DatabaseForeignKeyDefinition~new(name, x[1], x[2], x[3], x[4]))

      newColumn = .DatabaseColumn~new(name, type, nullable, unique, pk)
      newColumn~length = declaredLength
      newColumn~fixed = fixedLength
      if type = "VARCHAR" & \fixedLength & self~enforceLengths == .true then newColumn~padded = .true
      if (type = "VARCHAR" | type = "TEXT") & self~caselessTexts == .true then newColumn~caseless = .true
      if declaredPrecision \== .nil then do
        newColumn~precision = declaredPrecision
        newColumn~scale = declaredScale
      end
      newColumn~default = m["default"]; if m["checks"]~items > 0 then newColumn~checks = m["checks"]
      columns~append(newColumn)
    end
  end
  if tableChecks~items > 0 & columns~items > 0 then do; last = columns[columns~items]; if last~checks == .nil then last~checks = tableChecks; else last~checks~appendAll(tableChecks); end      /* those of the table are kept with its last column */
  fault = self~checkFault(tableName, columns); if fault \== .nil then return fault

  separator = ","
  nullToken = "\\N"
  if tail \= "" then do
    tailUpper = tail~translate
    if \tailUpper~startsWith("WITH") then return self~sqlFailure("Unexpected CREATE TABLE tail")
    options = tail~substr(5)~strip
    if options~left(1) \= "(" then return self~sqlFailure("WITH requires parenthesized options")
    q = self~matchingParen(options, 1)
    if q = 0 then return self~sqlFailure("WITH has unmatched '('")
    do option over self~splitList(options~substr(2, q - 2))
      pair = self~parseEquals(option)
      if pair == .nil then return self~sqlFailure("Invalid CREATE TABLE WITH option")
      key = pair[1]~translate
      if key = "SEPARATOR" then separator = pair[2]
      else if key = "NULLTOKEN" then nullToken = pair[2]
      else return self~sqlFailure("Unknown CREATE TABLE WITH option:" pair[1])
    end
  end

  return self~engine~createTable(tableName, columns, primaryKey, uniques, separator, nullToken, foreignKeys, "FD", 65536)

::method withoutConstraintName private
  use strict arg item
  parse var item w name rest; if w~upper == "CONSTRAINT" & rest \== "" then return rest~strip; return item
/* What stands behind the type of a column: -> .Directory("NOT NULL", "UNIQUE", "PRIMARY KEY", "default", "checks", "references" (table, column, on delete, on update), "fault").
   A word that is not known is passed over, as before. */
::method columnModifiers
  use strict arg text, type = "VARCHAR"
  m = .directory~new; m["NOT NULL"] = .false; m["UNIQUE"] = .false; m["PRIMARY KEY"] = .false; m["checks"] = .array~new; l = self~modifierTokens(text); n = l~items; i = 1; w = .array~new; do x over l; w~append(x~upper); end; w~append(""); w~append(""); w~append(""); w~append("")
  do while i <= n
    select case w[i]
      when "CONSTRAINT" then i += 2
      when "NOT" then do; if w[i + 1] == "NULL" then m["NOT NULL"] = .true; i += 2; end
      when "UNIQUE" then do; m["UNIQUE"] = .true; i += 1; end
      when "PRIMARY" then do; m["PRIMARY KEY"] = .true; i += 2; end
      when "CHECK" then do; if w[i + 1]~left(1) \== "(" then do; m["fault"] = self~sqlFailure("CHECK requires a condition in parentheses"); return m; end; m["checks"]~append(l[i + 1]~substr(2, l[i + 1]~length - 2)~strip); i += 2; end
      when "DEFAULT" then do
        i += 1; d = w[i]
        select
          when d == "" | wordPos(d, "NOT UNIQUE PRIMARY CHECK REFERENCES CONSTRAINT") > 0 then do      /* Db2: the default of its type */
            if wordPos(type~left(verify(type || "(", "(", "M") - 1), "INTEGER INT SMALLINT BIGINT DECIMAL NUMERIC FLOAT REAL DOUBLE BOOLEAN") > 0 then v = "0"; else select case type; when "DATE" then v = "CURRENT_DATE"; when "TIME" then v = "CURRENT_TIME"; when "TIMESTAMP", "DATETIME" then v = "CURRENT_TIMESTAMP"; otherwise v = "''"; end
          end
          when wordPos(d, "+ -") > 0 then do; v = d~changeStr("+", "") || l[i + 1]; i += 2; end
          when d == "CURRENT" & wordPos(w[i + 1], "DATE TIME TIMESTAMP") > 0 then do; v = "CURRENT_" || w[i + 1]; i += 2; end
          otherwise do; v = l[i]; i += 1; if i <= n then if l[i]~left(1) == "(" & v~left(1) \== "'" & v~left(1) \== "(" then do; v ||= l[i]; i += 1; end; end
        end
        m["default"] = v
      end
      when "REFERENCES" then do
        parent = l[i + 1]; i += 2; column = ""; if i <= n + 1 then if w[i]~left(1) == "(" then do; names = self~trimmedList(l[i]~substr(2, l[i]~length - 2)); if names~items \= 1 then do; m["fault"] = self~sqlUnsupported("A FOREIGN KEY of more than one column is not implemented"); return m; end; column = names[1]; i += 1; end
        if parent == .nil then do; m["fault"] = self~sqlFailure("REFERENCES requires a parent table"); return m; end
        actions = .directory~new; actions["DELETE"] = "RESTRICT"; actions["UPDATE"] = "RESTRICT"
        do while w[i] == "ON"
          what = w[i + 1]; a = w[i + 2]; i += 3; if a == "NO" | a == "SET" then do; a = a w[i]; i += 1; end
          if wordPos(what, "DELETE UPDATE") = 0 | (a \== "RESTRICT" & a \== "NO ACTION" & a \== "CASCADE" & a \== "SET NULL" & a \== "SET DEFAULT") then do; m["fault"] = self~sqlFailure("Unknown action of a FOREIGN KEY: ON" what a); return m; end
          if a == "SET DEFAULT" then do; m["fault"] = self~sqlUnsupported("FOREIGN KEY SET DEFAULT is not implemented"); return m; end; actions[what] = a
        end
        m["references"] = .array~of(parent, column, actions["DELETE"], actions["UPDATE"])
      end
      otherwise i += 1
    end
  end
  return m
::method modifierTokens private              /* words, quoted texts, and what stands in parentheses as one */
  use strict arg text
  l = .array~new; i = 1; n = text~length
  do while i <= n
    c = text~subChar(i)
    select
      when c == " " then i += 1
      when c == "(" then do; q = self~matchingParen(text, i); if q = 0 then q = n; l~append(text~substr(i, q - i + 1)); i = q + 1; end
      when c == "'" | c == '"' then do; q = i + 1; do while q <= n; if text~subChar(q) == c then if text~substr(q + 1, 1) == c then q += 1; else leave; q += 1; end; l~append(text~substr(i, q - i + 1)); i = q + 1; end
      when c == "+" | c == "-" then do; l~append(c); i += 1; end
      otherwise do; q = verify(text || " ", " ('""", "M", i); l~append(text~substr(i, q - i)); i = q; end
    end
  end
  return l
::method checkFault private                  /* a CHECK that cannot be read is refused here, not at the first row */
  use strict arg tableName, columns
  signal on syntax; d = .DatabaseCheckColumns~new(tableName, columns); do c over columns; if c~checks \== .nil then do x over c~checks; ignore = .DatabaseCheck~new(d, x); end; end; return .nil
syntax:
  a = condition("O")~additional; t = condition("O")~message; if a \== .nil then if a~isA(.Array) then if a~items > 0 then t = a[1]; return self~sqlUnsupported("CHECK" x":" t)

::method executeDropTable private
  use arg text
  tableName = text~substr(12)~strip
  if tableName = "" then return self~sqlFailure("DROP TABLE requires table name")
  return self~engine~dropTable(tableName)

/* dev22: which of the two ways a SELECT goes.  The shapes that the methods below answered wrongly go to SQLGeneralQuery first;
   what they refuse goes there afterwards.  Its own refusal changes nothing: then it is as it was. */
::method executeSelect private
  use arg text, sortBound = .nil
  m = text~translate      /* a name that no table has: with a sum or a join the methods below took it for NULL, or for a text */
  if m~pos(" GROUP BY ") > 0 | m~pos(" JOIN ") > 0 | m~pos("(") > 0 then do
    reader = .SQLGeneralQuery~new(self, self~engine); fault = reader~nameFault(text)
    if fault \== "" then return self~sqlParseFailure(fault)
    if reader~bound \== .nil then if reader~bound~looseKeys then do      /* dev23: ON A.D = B.D with 1 and 1.00 found nothing: the other ways join by the characters */
      rs = self~askGeneral(text); if rs \== .nil then return rs
    end
  end
  first = self~generalFirst(text)
  if first \== .false then do
    rs = self~askGeneral(text, first)
    if rs \== .nil then return rs
  end
  self~unsureOrder = .false; rs = self~byShape(text, sortBound)
  if self~unsureOrder == .true & rs~status = .Error~SUCCESS then if self~ordersTexts(text) then do      /* dev23: '10' and '9' were compared, or 'a' and 'A' where case does not count: as texts of a column? */
    other = self~askGeneral(text); if other \== .nil then if other~status = .Error~SUCCESS then return other
  end
  if rs~status = .Error~SUCCESS & rs~columnNames == .nil & rs~rows~items > 0 then do      /* the names in the order of the list, where they are known */
    names = self~selectOutputNames(text); values = rs~rows[1]~values
    if names \== .nil then do; do n over names; if \values~hasIndex(n) then do; names = .nil; leave; end; end; rs~columnNames = names; end
  end
  if first == .true | rs~status = .Error~SUCCESS then return rs
  if rs~error \= .Error~SQLPARSEERROR & rs~error \= .Error~SQLUNSUPPORTED then return rs      /* a table that is not there, a file that cannot be read */
  other = self~askGeneral(text)
  if other == .nil then return rs
  if other~status \= .Error~SUCCESS then return rs      /* both refuse: in the words that it always had */
  return other

::method byShape private                     /* a condition raised below is a failure here, so that the other way is still tried */
  use strict arg text, sortBound
  signal on syntax
  return self~executeSelectByShape(text, sortBound)
syntax:
  c = condition("O"); signal off syntax; messageText = c["MESSAGE"]; if messageText == .nil | messageText = "" then messageText = c["ADDITIONAL"]; if messageText == .nil then messageText = "SQL parser raised an ooRexx SYNTAX condition"
  return self~sqlParseFailure(messageText~string)

/* dev22: an UPDATE or DELETE that the methods below read only in part goes by the tree: -> its result, or .nil: it is for them */
::method changeGeneral private
  use strict arg text, verb, tableText, setText, whereText
  simple = tableText~words = 1 & self~maskQuoted(whereText setText)~translate~pos("SELECT ") = 0
  if simple then if \self~readsPredicate(whereText) then simple = .false
  if simple & verb == "UPDATE" then do item over self~splitList(setText); if item~strip~left(1) == "(" | (" "self~maskQuoted(item)~translate)~pos("CASE ") > 0 then simple = .false; end
  if simple then return .nil
  signal on syntax
  reader = .SQLGeneralQuery~new(self, self~engine)
  if verb == "DELETE" then do; plan = reader~deletePlan(text); signal off syntax; return self~engine~deleteWhere(plan~table, plan); end
  plan = reader~updatePlan(text); signal off syntax
  return self~runUpdatePlan(plan~table, self~engine~table(plan~table), plan)
syntax:
  a = condition("O")~additional
  if a \== .nil then if a~isA(.Array) then if a~items >= 2 then if a[2] == "WRONG" then return self~sqlParseFailure(a[1])
  return .nil
::method readsPredicate private
  use strict arg whereText
  if whereText = "" then return .true
  signal on syntax
  return .SQLPredicateParser~new~parse(whereText) \== .nil
syntax:
  return .false

::method unsure private                      /* is the order of these two texts another one than that of their column? */
  use strict arg a, b
  if self~caselessTexts == .true then return .true; if self~enforceLengths \== .true then return .false; return a \== b & a~strip("T") == b~strip("T")
::attribute unsureOrder private
::method ordersTexts private
  use strict arg text
  signal on syntax; reader = .SQLGeneralQuery~new(self, self~engine); tree = reader~read(text); tree~bind(.nil, reader); return reader~textSums | tree~textOrder
syntax:
  return .false
::method askGeneral private                  /* -> a result, or .nil: it does not read this query */
  use strict arg text, why = .false        /* RELATED: only when a subquery in it reads the row around it; LINKED: only when the tables behind commas are found by a = b */
  signal on syntax
  reader = .SQLGeneralQuery~new(self, self~engine); tree = reader~read(text); tree~bind(.nil, reader)
  if why == "RELATED" then if \reader~related then return .nil
  if why == "LINKED" then if \tree~linked then return .nil
  return reader~resultOf(tree)
syntax:
  a = condition("O")~additional
  if a \== .nil then if a~isA(.Array) then if a~items >= 2 then if a[2] == "WRONG" then return self~sqlParseFailure(a[1])
  return .nil

::method generalFirst private
  use strict arg text
  m = " " || self~maskQuoted(text)~translate || " "
  if m~pos("(SELECT ") > 0 | m~pos("( SELECT ") > 0 then return "RELATED"
  if self~caselessTexts == .true | self~enforceLengths == .true then if m~pos("(DISTINCT ") > 0 | m~pos(" GROUP BY ") > 0 then return .true      /* 'ab' and 'ab ' are one group there */
  f = m~pos(" FROM "); if f = 0 then return .false
  stop = m~length; do w over .array~of(" WHERE ", " GROUP BY ", " HAVING ", " ORDER BY "); p = m~pos(w, f); if p > 0 & p < stop then stop = p; end
  list = m~substr(f + 6, stop - f - 6)~strip; if list~pos(",") = 0 then return m~word(2) == "DISTINCT" & m~pos(" ORDER BY ") = 0      /* 1 and 1.00 are one value */
  seen = .set~new; do x over list~makeArray(","); w = x~word(1); if seen~hasIndex(w) then return .true; seen~put(w); end      /* one table twice behind commas */
  if list~makeArray(",")~items = 2 then return "LINKED"      /* FROM A, B WHERE A.X = B.Y: every pair of rows was made first */
  return .false

::method executeSelectByShape private
  use arg text, sortBound = .nil
  upper = text~translate
  unsupported = self~unsupportedSelectReason(text)
  if unsupported \= "" then return self~sqlUnsupported(unsupported)
  fromPos = self~findTopLevelKeyword(text, " FROM ")
  if fromPos = 0 then return self~sqlFailure("SELECT requires FROM")
  projection = text~substr(8, fromPos - 8)~strip
  if projection = "" then return self~sqlFailure("SELECT requires projection")
  distinct = .false
  projectionUpper = projection~translate
  if projectionUpper~startsWith("DISTINCT ") then do
    distinct = .true
    projection = projection~substr(10)~strip
    if projection = "" then return self~sqlFailure("DISTINCT requires projection")
  end
  rest = text~substr(fromPos + 6)~strip
  rest = self~normalizeInnerJoinSyntax(rest)
  rest = self~normalizeOuterJoinSyntax(rest)
  restUpper = self~maskQuoted(rest)~translate      /* dev18: JOIN inside a quoted text is data */
  if restUpper~endsWith(" WHERE") then return self~sqlParseFailure("WHERE requires a predicate")

  if distinct then do
    semanticOrderPos = self~findTopLevelKeyword(rest, " ORDER BY ")
    semanticGroupPos = self~findTopLevelKeyword(rest, " GROUP BY ")
    if semanticOrderPos > 0 & semanticGroupPos = 0 then do
      semanticOrder = rest~substr(semanticOrderPos + 10)~strip
      if self~projectionHasTopLevelAggregate(semanticOrder) & \self~projectionHasTopLevelAggregate(projection) then ,
        return self~sqlParseFailure("DISTINCT ORDER BY aggregate requires an explicit GROUP BY or projected aggregate")
    end
  end

  if self~projectionHasWindow(projection) then return self~executeWindowSelect(projection, rest, distinct)

  aggregateResult = self~executeAggregateSelect(projection, rest, distinct)
  if aggregateResult \== .nil then return aggregateResult

  orderBy = ""
  orderPos = self~findTopLevelKeyword(rest, " ORDER BY ")
  if orderPos > 0 then do
    orderBy = rest~substr(orderPos + 10)~strip
    if orderBy~translate~pos("CASE ") > 0 then orderBy = self~expandOrderByProjectionAliases(orderBy, projection)
    rest = rest~left(orderPos - 1)~strip
    restUpper = self~maskQuoted(rest)~translate      /* dev18: JOIN inside a quoted text is data */
  end

  if rest~strip~left(1) = "(" then do
    derivedResult = self~executeDerivedSelect(projection, rest, orderBy, distinct)
    if derivedResult \== .nil then return derivedResult
  end

  fullJoinPos = restUpper~pos(" FULL JOIN ")
  if fullJoinPos > 0 then do
    queryResult = self~executeFullJoinSelect(projection, rest, orderBy, distinct)
    return queryResult
  end

  rightJoinPos = restUpper~pos(" RIGHT JOIN ")
  if rightJoinPos > 0 then do
    queryResult = self~executeRightJoinSelect(projection, rest, orderBy, distinct)
    return queryResult
  end

  leftJoinPos = restUpper~pos(" LEFT JOIN ")
  if leftJoinPos > 0 then do
    queryResult = self~executeLeftJoinSelect(projection, rest, orderBy, distinct)
    return queryResult
  end

  naturalJoinPos = restUpper~pos(" NATURAL JOIN ")
  if naturalJoinPos > 0 then return self~executeNaturalJoinSelect(projection, rest, orderBy, distinct)

  joinPos = restUpper~pos(" JOIN ")
  if joinPos > 0 then do
    nextJoinPos = restUpper~pos(" JOIN ", joinPos + 1)
    if nextJoinPos > 0 then return self~executeInnerJoinChainSelect(projection, rest, orderBy, distinct)
    queryResult = self~executeJoinSelect(projection, rest, joinPos, orderBy)
    if queryResult~status \= .Error~SUCCESS then return queryResult
    if distinct then queryResult = self~applyDistinct(queryResult)
    return queryResult
  end

  fromHead = rest
  whereHeadPos = restUpper~pos(" WHERE ")
  if whereHeadPos > 0 then fromHead = rest~left(whereHeadPos - 1)~strip
  if fromHead~pos(",") > 0 then return self~executeCrossJoinSelect(projection, rest, orderBy, distinct)

  wherePos = restUpper~pos(" WHERE ")
  if wherePos = 0 then do
    tableRefText = rest
    predicate = .nil
  end
  else do
    tableRefText = rest~left(wherePos - 1)~strip
    predicateText = rest~substr(wherePos + 7)~strip
    if predicateText = "" then return self~sqlParseFailure("WHERE requires a predicate")
    existsResult = self~executeExistsSubquerySelect(projection, tableRefText, predicateText, orderBy, distinct)
    if existsResult \== .nil then return existsResult
    expandedSet = self~expandSetSubqueryPredicates(predicateText)
    if expandedSet["error"] \== .nil then return expandedSet["error"]
    predicateText = expandedSet["text"]
    inResult = self~executeInSubquerySelect(projection, tableRefText, predicateText, orderBy, distinct)
    if inResult \== .nil then return inResult
    /* dev18: WHERE ID = (SELECT MAX(ID) FROM V): a subquery that stands for one value and needs nothing of the
       outer row is worked out once.  It said "Unexpected predicate token: SELECT". */
    if self~findScalarSubqueryOpen(predicateText) > 0 then do
      free = self~bindFreeScalarSubqueries(predicateText)
      if free["error"] \== .nil then return free["error"]
      predicateText = free["text"]
    end
    predicate = .SQLPredicateParser~new~parse(predicateText)
  end
  ref = self~parseTableRef(tableRefText)
  if ref == .nil then return self~sqlFailure("Invalid table reference")
  tableName = ref["table"]
  alias = ref["alias"]
  t = self~engine~table(tableName)
  if t == .nil then do
    if predicate == .nil then return self~engine~selectAll(tableName)
    return self~engine~selectWhere(tableName, predicate)
  end
  relation = .SQLRelationDefinition~new(t~definition, alias)
  if predicate \== .nil then do
    if \self~normalizeSinglePredicate(predicate, relation) then return self~sqlFailure("Unknown or ambiguous WHERE column")
    queryResult = self~engine~selectWhere(tableName, predicate)
    if queryResult~status = .Error~SUCCESS then self~engine~queryPatternLog~record(tableName, predicate, queryResult~rowsScanned, queryResult~rows~items)
  end
  else queryResult = self~engine~selectAll(tableName)
  if queryResult~status \= .Error~SUCCESS then return queryResult
  preOrder = self~resolvedOrderBy(orderBy, relation)
  if preOrder \== .nil then do
    queryResult = self~applyOrderBy(queryResult, preOrder, sortBound)
    if queryResult~status \= .Error~SUCCESS then return queryResult
    orderBy = ""
  end
  else if orderBy \= "" then do
    orderUpper = orderBy~translate
    if orderUpper~pos("CASE ") > 0 | orderBy~pos("||") > 0 | orderBy~pos("(") > 0 then do
      queryResult = self~applyExpressionOrderBy(queryResult, orderBy, relation)
      if queryResult~status \= .Error~SUCCESS then return queryResult
      orderBy = ""
    end
  end
  queryResult = self~applyProjection(queryResult, projection, relation)
  if queryResult~status \= .Error~SUCCESS then return queryResult
  if distinct then queryResult = self~applyDistinct(queryResult)
  return self~applyOrderBy(queryResult, orderBy, sortBound)

::method projectionHasWindow private
  use arg projection
  upper = projection~translate
  return upper~pos(" OVER ") > 0

::method executeWindowSelect private
  use arg projection, rest, distinct = .false
  if distinct then return self~sqlUnsupported("DISTINCT with window projection is not implemented")

  orderBy = ""
  orderPos = self~findTopLevelKeyword(rest, " ORDER BY ")
  if orderPos > 0 then do
    orderBy = rest~substr(orderPos + 10)~strip
    rest = rest~left(orderPos - 1)~strip
  end

  -- DISTINCT does not create an implicit grouping context.  In particular,
  -- SELECT DISTINCT x ORDER BY AVG(y) must not be "repaired" into GROUP BY x.
  if distinct & groupPos = 0 then do
    if self~projectionHasTopLevelAggregate(orderBy) & \self~projectionHasTopLevelAggregate(projection) then ,
      return self~sqlParseFailure("DISTINCT ORDER BY aggregate requires an explicit GROUP BY or projected aggregate")
  end

  namedWindowName = ""
  namedWindowBody = ""
  windowClausePos = self~findTopLevelKeyword(rest, " WINDOW ")
  if windowClausePos > 0 then do
    windowClause = rest~substr(windowClausePos + 8)~strip
    rest = rest~left(windowClausePos - 1)~strip
    asPos = self~findTopLevelKeyword(" " || windowClause, " AS ")
    if asPos = 0 then return self~sqlParseFailure("Invalid WINDOW clause")
    asPos -= 1
    namedWindowName = windowClause~left(asPos - 1)~strip
    namedWindowBody = windowClause~substr(asPos + 4)~strip
    if namedWindowName = "" | namedWindowName~space~words \= 1 then return self~sqlParseFailure("Invalid WINDOW name")
    if namedWindowBody~left(1) \= "(" then return self~sqlParseFailure("WINDOW definition requires parentheses")
    if self~matchingParen(namedWindowBody, 1) \= namedWindowBody~length then return self~sqlParseFailure("Invalid WINDOW definition")
  end

  whereText = ""
  wherePos = self~findTopLevelKeyword(rest, " WHERE ")
  if wherePos > 0 then do
    whereText = rest~substr(wherePos + 7)~strip
    rest = rest~left(wherePos - 1)~strip
  end

  sourceRows = .nil
  sourceScanned = 0
  if rest~strip~left(1) = "(" then do
    source = self~buildDerivedAggregateSource(rest)
    if source == .nil then return self~sqlUnsupported("Window FROM source is not implemented")
    relation = source["relation"]
    sourceRows = source["rows"]
    sourceScanned = source["rowsScanned"]
  end
  else do
    ref = self~parseTableRef(rest)
    if ref == .nil then return self~sqlUnsupported("Window FROM source is not implemented")
    tableObj = self~engine~table(ref["table"])
    if tableObj == .nil then return self~sqlFailure("Table not found: " || ref["table"])
    relation = .SQLRelationDefinition~new(tableObj~definition, ref["alias"])
    sourceRows = tableObj~readRows
    sourceScanned = sourceRows~items
  end

  specs = .array~new
  windowDefinition = .nil
  do specText over self~splitList(projection)
    spec = self~parseProjectionSpec(specText)
    if spec == .nil then return self~sqlParseFailure("Invalid window projection: " || specText)
    expression = spec["expression"]
    if expression~translate~pos(" OVER ") > 0 then do
      windowExpression = expression
      if namedWindowName \= "" then do
        overPos = self~findTopLevelKeyword(expression, " OVER ")
        if overPos > 0 then do
          overTarget = expression~substr(overPos + 6)~strip
          if overTarget~caselessEquals(namedWindowName) then windowExpression = expression~left(overPos - 1)~strip || " OVER " || namedWindowBody
        end
      end
      win = self~parseWindowExpression(windowExpression, relation)
      if win == .nil then return self~sqlUnsupported("Window expression is outside the supported window surface: " || expression)
      if win["orderPhysical"] \= "" then do
        if windowDefinition == .nil then windowDefinition = win
        else do
          if win["partitionPhysical"] \= windowDefinition["partitionPhysical"] then return self~sqlUnsupported("Multiple differing ordered window definitions are not implemented")
          if \win["orderPhysical"]~caselessEquals(windowDefinition["orderPhysical"]) then return self~sqlUnsupported("Multiple differing ordered window definitions are not implemented")
          if win["orderDirection"] \= windowDefinition["orderDirection"] then return self~sqlUnsupported("Multiple differing ordered window definitions are not implemented")
        end
      end
      spec["window"] = win
    end
    specs~append(spec)
  end
  rows = sourceRows
  if whereText \= "" then do
    predicate = .SQLPredicateParser~new~parse(whereText)
    if predicate == .nil then return self~sqlParseFailure("Invalid window WHERE predicate")
    filtered = .array~new
    do row over rows
      if predicate~evaluate(row, relation) == .true then filtered~append(row)
    end
    rows = filtered
  end

  -- Ordered windows use one compatible physical ordering. Partition-wide
  -- aggregates do not impose an ordering and are evaluated over the complete
  -- partition independently.
  if windowDefinition \== .nil then do
    i = 2
    do while i <= rows~items
      current = rows[i]
      j = i - 1
      do while j >= 1
        if self~compareWindowRows(rows[j], current, windowDefinition) <= 0 then leave
        rows[j + 1] = rows[j]
        j -= 1
      end
      rows[j + 1] = current
      i += 1
    end
  end

  outRows = .array~new

  -- The rows are now in the common ordered-window sequence.  Precompute each
  -- row's partition bounds so offset/navigation and NTILE functions can look
  -- sideways without disturbing the running aggregate state.
  partitionStarts = .array~new
  partitionEnds = .array~new
  if windowDefinition \== .nil & rows~items > 0 then do
    startAt = 1
    do i = 1 to rows~items
      atEnd = i = rows~items
      if \atEnd then do
        samePartition = .true
        if windowDefinition["partitionPhysical"] \= "" then do
          lv = rows[i][windowDefinition["partitionPhysical"]]
          rv = rows[i + 1][windowDefinition["partitionPhysical"]]
          samePartition = self~compareScalarValues(lv, rv) = 0
        end
        if samePartition then iterate
      end
      do j = startAt to i
        partitionStarts[j] = startAt
        partitionEnds[j] = i
      end
      startAt = i + 1
    end
  end

  currentPartition = .nil
  runningStates = .table~new
  rowNumber = 0
  currentRank = 0
  denseRank = 0
  previousOrder = .nil
  havePreviousOrder = .false

  rowIndex = 0
  do sourceRow over rows
    rowIndex += 1
    partitionKey = "<ALL>"
    if windowDefinition \== .nil then do
      if windowDefinition["partitionPhysical"] \= "" then do
        partitionValue = sourceRow[windowDefinition["partitionPhysical"]]
        partitionKey = "<NULL>"
        if partitionValue \== .nil then partitionKey = partitionValue~string
      end
    end
    if currentPartition == .nil | currentPartition \= partitionKey then do
      currentPartition = partitionKey
      runningStates = .table~new
      rowNumber = 0
      currentRank = 0
      denseRank = 0
      previousOrder = .nil
      havePreviousOrder = .false
    end

    rowNumber += 1
    if windowDefinition \== .nil then do
      orderValue = sourceRow[windowDefinition["orderPhysical"]]
      if \havePreviousOrder then do
        currentRank = 1
        denseRank = 1
        previousOrder = orderValue
        havePreviousOrder = .true
      end
      else if self~compareScalarValues(orderValue, previousOrder) \= 0 then do
        currentRank = rowNumber
        denseRank += 1
        previousOrder = orderValue
      end
    end

    values = .table~new
    do spec over specs
      outputName = spec["alias"]
      if spec["window"] \== .nil then do
        win = spec["window"]
        functionName = win["function"]
        if outputName = "" then outputName = spec["expression"]

        if win["orderPhysical"] = "" then values[outputName] = self~partitionWindowAggregate(rows, sourceRow, win)
        else select
          when functionName = "ROW_NUMBER" then values[outputName] = rowNumber
          when functionName = "RANK" then values[outputName] = currentRank
          when functionName = "DENSE_RANK" then values[outputName] = denseRank
          when functionName = "LAG" then do
            targetIndex = rowIndex - win["offset"]
            if targetIndex < partitionStarts[rowIndex] then values[outputName] = win["defaultValue"]
            else values[outputName] = rows[targetIndex][win["valuePhysical"]]
          end
          when functionName = "LEAD" then do
            targetIndex = rowIndex + win["offset"]
            if targetIndex > partitionEnds[rowIndex] then values[outputName] = win["defaultValue"]
            else values[outputName] = rows[targetIndex][win["valuePhysical"]]
          end
          when functionName = "NTILE" then do
            partitionSize = partitionEnds[rowIndex] - partitionStarts[rowIndex] + 1
            position = rowIndex - partitionStarts[rowIndex] + 1
            bucketCount = win["ntileBuckets"]
            baseSize = partitionSize % bucketCount
            largerBuckets = partitionSize // bucketCount
            largeSpan = (baseSize + 1) * largerBuckets
            if position <= largeSpan then values[outputName] = trunc((position - 1) / (baseSize + 1)) + 1
            else do
              if baseSize = 0 then values[outputName] = largerBuckets
              else values[outputName] = largerBuckets + trunc((position - largeSpan - 1) / baseSize) + 1
            end
          end
          otherwise do
            stateKey = spec["expression"]~translate
            state = runningStates[stateKey]
            if state == .nil then do
              state = .table~new
              state["sum"] = 0
              state["count"] = 0
              state["min"] = .nil
              state["max"] = .nil
            end

            sourceValue = .nil
            if win["valuePhysical"] \= "*" then sourceValue = sourceRow[win["valuePhysical"]]

            if functionName = "COUNT" then do
              if win["valuePhysical"] = "*" | sourceValue \== .nil then state["count"] = state["count"] + 1
              values[outputName] = state["count"]
            end
            else do
              if sourceValue \== .nil then do
                if (functionName = "SUM" | functionName = "AVG") & \datatype(sourceValue~string, "N") then return self~sqlFailure("Window " || functionName || " requires numeric values")
                if functionName = "SUM" | functionName = "AVG" then state["sum"] = state["sum"] + sourceValue
                state["count"] = state["count"] + 1
                if state["min"] == .nil | self~compareScalarValues(sourceValue, state["min"]) < 0 then state["min"] = sourceValue
                if state["max"] == .nil | self~compareScalarValues(sourceValue, state["max"]) > 0 then state["max"] = sourceValue
              end
              select
                when functionName = "SUM" then do
                  if state["count"] = 0 then values[outputName] = .nil
                  else values[outputName] = state["sum"]
                end
                when functionName = "AVG" then do
                  if state["count"] = 0 then values[outputName] = .nil
                  else values[outputName] = sqlQuotient(state["sum"], state["count"])
                end
                when functionName = "MIN" then values[outputName] = state["min"]
                when functionName = "MAX" then values[outputName] = state["max"]
                otherwise return self~sqlUnsupported("Window function is not implemented: " || functionName)
              end
            end
            runningStates[stateKey] = state
          end
        end
      end
      else do
        evaluated = self~evaluateProjectionExpression(spec["expression"], sourceRow, relation)
        if \evaluated["ok"] then return self~sqlUnsupported("Window SELECT projection expression is not implemented: " || spec["expression"])
        if outputName = "" then do
          resolved = relation~resolve(spec["expression"])
          if resolved == .nil then outputName = spec["expression"]
          else if spec["expression"]~pos(".") > 0 then outputName = spec["expression"]
          else outputName = resolved["sourceColumn"]
        end
        values[outputName] = evaluated["value"]
      end
    end
    outRows~append(.DatabaseRow~new(values))
  end

  rs = .DatabaseResult~new(.DatabaseOperationType~SELECT)
  rs~rows = outRows
  rs~affectedRows = outRows~items
  rs~rowsScanned = sourceScanned
  rs~accessPath = "WINDOW_RUNNING_SCAN"
  return self~applyOrderBy(rs, orderBy)

::method parseWindowExpression private
  use arg expression, relation
  text = expression~strip
  overPos = self~findTopLevelKeyword(text, " OVER ")
  if overPos = 0 then return .nil
  functionText = text~left(overPos - 1)~strip
  windowText = text~substr(overPos + 6)~strip
  functionUpper = functionText~translate

  functionName = ""
  valueRef = ""
  valuePhysical = ""
  offset = 1
  defaultValue = .nil
  ntileBuckets = 0
  if functionUpper = "ROW_NUMBER()" then functionName = "ROW_NUMBER"
  else if functionUpper = "RANK()" then functionName = "RANK"
  else if functionUpper = "DENSE_RANK()" then functionName = "DENSE_RANK"
  else do
    open = functionText~pos("(")
    if open = 0 then return .nil
    if self~matchingParen(functionText, open) \= functionText~length then return .nil
    functionName = functionText~left(open - 1)~strip~translate
    args = self~splitList(functionText~substr(open + 1, functionText~length - open - 1)~strip)

    if functionName = "LAG" | functionName = "LEAD" then do
      if args~items < 1 | args~items > 3 then return .nil
      valueRef = args[1]~strip
      valueResolved = relation~resolve(valueRef)
      if valueResolved == .nil then return .nil
      valuePhysical = valueResolved["physicalName"]
      if args~items >= 2 then do
        offsetText = args[2]~strip
        if \datatype(offsetText, "W") then return .nil
        offset = offsetText
        if offset < 0 then return .nil
      end
      if args~items = 3 then do
        defaultText = args[3]~strip
        if defaultText~translate = "NULL" then defaultValue = .nil
        else if datatype(defaultText, "N") then defaultValue = defaultText
        else if defaultText~length >= 2 & defaultText~left(1) = "'" & defaultText~right(1) = "'" then defaultValue = self~unquote(defaultText)
        else return .nil
      end
    end
    else if functionName = "NTILE" then do
      if args~items \= 1 then return .nil
      bucketText = args[1]~strip
      if \datatype(bucketText, "W") then return .nil
      ntileBuckets = bucketText
      if ntileBuckets <= 0 then return .nil
    end
    else do
      if functionName \= "SUM" & functionName \= "COUNT" & functionName \= "AVG" & functionName \= "MIN" & functionName \= "MAX" then return .nil
      if args~items \= 1 then return .nil
      valueRef = args[1]~strip
      if functionName = "COUNT" & valueRef = "*" then valuePhysical = "*"
      else do
        valueResolved = relation~resolve(valueRef)
        if valueResolved == .nil then return .nil
        valuePhysical = valueResolved["physicalName"]
      end
    end
  end

  if windowText~left(1) \= "(" then return .nil
  close = self~matchingParen(windowText, 1)
  if close \= windowText~length then return .nil
  body = windowText~substr(2, windowText~length - 2)~strip

  partitionPhysical = ""
  orderPhysical = ""
  orderDirection = "ASC"
  frameText = ""

  -- Empty OVER() and PARTITION BY-only windows are complete-partition
  -- aggregates. Ranking functions still require ORDER BY.
  if body = "" then do
    if functionName = "ROW_NUMBER" | functionName = "RANK" | functionName = "DENSE_RANK" then return .nil
  end
  else do
    if body~translate~startsWith("ORDER BY ") then do
      beforeOrder = ""
      afterOrder = body~substr(10)~strip
    end
    else do
      orderPos = self~findTopLevelKeyword(" " || body, " ORDER BY ")
      if orderPos > 0 then do
        orderPos -= 1
        beforeOrder = body~left(orderPos - 1)~strip
        afterOrder = body~substr(orderPos + 10)~strip
      end
      else do
        beforeOrder = body
        afterOrder = ""
      end
    end

    if beforeOrder \= "" then do
      if \beforeOrder~translate~startsWith("PARTITION BY ") then return .nil
      partitionRef = beforeOrder~substr(14)~strip
      if partitionRef~space~words \= 1 then return .nil
      partitionResolved = relation~resolve(partitionRef)
      if partitionResolved == .nil then return .nil
      partitionPhysical = partitionResolved["physicalName"]
    end

    if afterOrder \= "" then do
      rowsPos = afterOrder~translate~pos(" ROWS BETWEEN ")
      if rowsPos > 0 then do
        orderPart = afterOrder~left(rowsPos - 1)~strip
        frameText = afterOrder~substr(rowsPos + 14)~strip~translate
        if frameText \= "UNBOUNDED PRECEDING AND CURRENT ROW" then return .nil
      end
      else orderPart = afterOrder

      orderDirection = "ASC"
      words = orderPart~space
      if words~words = 2 then do
        maybeDir = words~word(2)~translate
        if maybeDir \= "ASC" & maybeDir \= "DESC" then return .nil
        orderDirection = maybeDir
        orderRef = words~word(1)
      end
      else if words~words = 1 then orderRef = words
      else return .nil
      orderResolved = relation~resolve(orderRef)
      if orderResolved == .nil then return .nil
      orderPhysical = orderResolved["physicalName"]
    end
  end

  if functionName = "ROW_NUMBER" | functionName = "RANK" | functionName = "DENSE_RANK" | functionName = "LAG" | functionName = "LEAD" | functionName = "NTILE" then do
    if orderPhysical = "" then return .nil
    if frameText \= "" then return .nil
  end
  else do
    -- If an aggregate window has ORDER BY, require the explicit running ROWS
    -- frame. Without ORDER BY it is a whole-partition aggregate.
    if orderPhysical \= "" & frameText = "" then return .nil
  end

  win = .table~new
  win["function"] = functionName
  win["valuePhysical"] = valuePhysical
  win["offset"] = offset
  win["defaultValue"] = defaultValue
  win["ntileBuckets"] = ntileBuckets
  win["partitionPhysical"] = partitionPhysical
  win["orderPhysical"] = orderPhysical
  win["orderDirection"] = orderDirection
  return win

::method partitionWindowAggregate private
  use arg rows, currentRow, win
  functionName = win["function"]
  partitionPhysical = win["partitionPhysical"]
  valuePhysical = win["valuePhysical"]
  sum = 0
  count = 0
  minValue = .nil
  maxValue = .nil

  currentPartition = .nil
  if partitionPhysical \= "" then currentPartition = currentRow[partitionPhysical]

  do row over rows
    if partitionPhysical \= "" then do
      candidatePartition = row[partitionPhysical]
      samePartition = .false
      if currentPartition == .nil & candidatePartition == .nil then samePartition = .true
      else if currentPartition \== .nil & candidatePartition \== .nil then ,
        samePartition = self~compareScalarValues(currentPartition, candidatePartition) = 0
      if \samePartition then iterate
    end

    if functionName = "COUNT" & valuePhysical = "*" then do
      count += 1
      iterate
    end

    value = row[valuePhysical]
    if value == .nil then iterate
    if (functionName = "SUM" | functionName = "AVG") & \datatype(value~string, "N") then return .nil
    count += 1
    if functionName = "SUM" | functionName = "AVG" then sum += value
    if minValue == .nil | self~compareScalarValues(value, minValue) < 0 then minValue = value
    if maxValue == .nil | self~compareScalarValues(value, maxValue) > 0 then maxValue = value
  end

  select
    when functionName = "COUNT" then return count
    when functionName = "SUM" then do
      if count = 0 then return .nil
      return sum
    end
    when functionName = "AVG" then do
      if count = 0 then return .nil
      return sqlQuotient(sum, count)
    end
    when functionName = "MIN" then return minValue
    when functionName = "MAX" then return maxValue
    otherwise return .nil
  end

::method compareWindowRows private
  use arg leftRow, rightRow, win
  if win["partitionPhysical"] \= "" then do
    lp = leftRow[win["partitionPhysical"]]
    rp = rightRow[win["partitionPhysical"]]
    cmp = self~compareScalarValues(lp, rp)
    if cmp \= 0 then return cmp
  end
  cmp = self~compareScalarValues(leftRow[win["orderPhysical"]], rightRow[win["orderPhysical"]])
  if win["orderDirection"] = "DESC" then cmp = 0 - cmp
  return cmp

::method executeJoinSelect private
  use arg projection, rest, joinPos, orderBy = ""
  leftRefText = rest~left(joinPos - 1)~strip
  leftRef = self~parseTableRef(leftRefText)
  if leftRef == .nil then return self~sqlFailure("Invalid left table reference")
  afterJoin = rest~substr(joinPos + 6)~strip
  afterUpper = afterJoin~translate
  onPos = afterUpper~pos(" ON ")
  if onPos = 0 then return self~sqlFailure("JOIN requires ON")
  rightRefText = afterJoin~left(onPos - 1)~strip
  rightRef = self~parseTableRef(rightRefText)
  if rightRef == .nil then return self~sqlFailure("Invalid right table reference")
  -- v0.22: the two-table engine join qualifies rows by physical table name.
  -- A self-join therefore needs the alias-aware relational path or the two
  -- copies overwrite each other. Reuse the generic inner hash-chain executor.
  if leftRef["table"]~caselessEquals(rightRef["table"]) then return self~executeInnerJoinChainSelect(projection, rest, orderBy, .false)
  onAndWhere = afterJoin~substr(onPos + 4)~strip
  onUpper = onAndWhere~translate
  wherePos = onUpper~pos(" WHERE ")
  if wherePos = 0 then do
    onText = onAndWhere
    predicate = .nil
  end
  else do
    onText = onAndWhere~left(wherePos - 1)~strip
    predicateText = onAndWhere~substr(wherePos + 7)~strip
    expandedSet = self~expandSetSubqueryPredicates(predicateText)
    if expandedSet["error"] \== .nil then return expandedSet["error"]
    predicateText = expandedSet["text"]
    predicate = .SQLPredicateParser~new~parse(predicateText)
  end
  -- v0.72: keep the specialised two-table engine path only for a single
  -- column equality.  Compound/general ON expressions belong to the
  -- alias-aware relational join evaluator, which can use an equality term as
  -- an optimisation without mistaking the rest of the predicate for a column.
  onPredicate = .SQLPredicateParser~new~parse(onText)
  if onPredicate == .nil then return self~sqlParseFailure("Invalid JOIN ON predicate")
  if \onPredicate~isA(.SQLColumnComparisonPredicate) then return self~executeInnerJoinChainSelect(projection, rest, orderBy, .false)
  if onPredicate~operator \= "=" then return self~executeInnerJoinChainSelect(projection, rest, orderBy, .false)
  leftOnRef = onPredicate~leftReference
  rightOnRef = onPredicate~rightReference

  leftTable = leftRef["table"]
  leftAlias = leftRef["alias"]
  rightTable = rightRef["table"]
  rightAlias = rightRef["alias"]
  leftObj = self~engine~table(leftTable)
  rightObj = self~engine~table(rightTable)
  if leftObj == .nil then return self~sqlFailure("Table not found: " || leftTable)
  if rightObj == .nil then return self~sqlFailure("Table not found: " || rightTable)
  relation = .SQLRelationDefinition~new(leftObj~definition, leftAlias, rightObj~definition, rightAlias)
  leftResolved = relation~resolve(leftOnRef)
  rightResolved = relation~resolve(rightOnRef)
  if leftResolved == .nil then return self~sqlFailure("Unknown or ambiguous JOIN left column")
  if rightResolved == .nil then return self~sqlFailure("Unknown or ambiguous JOIN right column")
  if leftResolved["side"] = rightResolved["side"] then return self~sqlFailure("JOIN ON must reference both tables")
  if leftResolved["side"] = "LEFT" then do
    leftColumn = leftResolved["sourceColumn"]
    rightColumn = rightResolved["sourceColumn"]
  end
  else do
    leftColumn = rightResolved["sourceColumn"]
    rightColumn = leftResolved["sourceColumn"]
  end

  prefilter = .nil
  if predicate \== .nil then prefilter = self~simpleJoinPrefilter(predicate, relation)
  usePrefilter = .false
  snap = self~engine~joinMapSnapshot(leftTable, leftColumn, rightTable, rightColumn)
  if prefilter \== .nil then do
    if snap == .nil then usePrefilter = .true
    else do
      joinMapCost = .nil
      if snap~relationTo(leftObj~generation, rightObj~generation) = "CURRENT" then joinMapCost = snap~rowSnapshotCount
      if prefilter["side"] = "LEFT" then do
        candidates = self~engine~currentIndexCandidateCount(leftTable, prefilter["predicate"]~column, prefilter["predicate"]~value)
        otherRows = self~engine~tableRowCount(rightTable)
      end
      else do
        candidates = self~engine~currentIndexCandidateCount(rightTable, prefilter["predicate"]~column, prefilter["predicate"]~value)
        otherRows = self~engine~tableRowCount(leftTable)
      end
      prefilterCost = .DatabaseCostModel~new~equalityPrefilterCost(candidates, otherRows)
      choice = .DatabaseCostModel~new~chooseJoinPlan(joinMapCost, prefilterCost)
      if choice = "PREFILTER" then usePrefilter = .true
    end
  end

  if usePrefilter then do
    queryResult = self~engine~selectJoinWithSidePredicate(leftTable, leftColumn, rightTable, rightColumn, prefilter["side"], prefilter["predicate"])
  end
  else queryResult = self~engine~selectJoin(leftTable, leftColumn, rightTable, rightColumn)
  if queryResult~status \= .Error~SUCCESS then return queryResult

  self~engine~queryPatternLog~recordJoin(leftTable, leftColumn, rightTable, rightColumn, queryResult~rowsScanned, queryResult~rows~items)
  if predicate \== .nil then do
    filteredRows = .array~new
    do row over queryResult~rows
      if predicate~evaluate(row, relation) == .true then filteredRows~append(row)
    end
    queryResult~rows = filteredRows
    queryResult~affectedRows = filteredRows~items
  end
  if orderBy \= "" then do
    queryResult = self~applyExpressionOrderBy(queryResult, orderBy, relation)
    if queryResult~status \= .Error~SUCCESS then return queryResult
  end
  return self~applyProjection(queryResult, projection, relation)

::method normalizeInnerJoinSyntax private
  use arg text
  out = text
  do forever
    upper = self~maskQuoted(out)~translate
    p = upper~pos(" INNER JOIN ")
    if p = 0 then leave
    out = out~left(p) || out~substr(p + 7)
  end
  return out

::method normalizeOuterJoinSyntax private
  use arg text
  out = text
  do forever
    upper = self~maskQuoted(out)~translate
    p = upper~pos(" RIGHT OUTER JOIN ")
    if p = 0 then leave
    out = out~left(p) || "RIGHT JOIN " || out~substr(p + 18)
  end
  do forever
    upper = self~maskQuoted(out)~translate
    p = upper~pos(" FULL OUTER JOIN ")
    if p = 0 then leave
    out = out~left(p) || "FULL JOIN " || out~substr(p + 17)
  end
  return out

::method naturalJoinKey private
  use arg row, names
  key = ""
  do name over names
    value = row[name]
    if value == .nil then return .nil
    s = value~string
    key ||= s~length || ":" || s || ";"
  end
  return key

::method executeNaturalJoinSelect private
  use arg projection, rest, orderBy, distinct = .false

  whereText = ""
  wherePos = self~findTopLevelKeyword(rest, " WHERE ")
  if wherePos > 0 then do
    whereText = rest~substr(wherePos + 7)~strip
    rest = rest~left(wherePos - 1)~strip
    if whereText = "" then return self~sqlParseFailure("WHERE requires a predicate")
  end

  naturalPos = rest~translate~pos(" NATURAL JOIN ")
  if naturalPos = 0 then return self~sqlParseFailure("NATURAL JOIN requires a joined table")
  if rest~translate~pos(" NATURAL JOIN ", naturalPos + 1) > 0 then ,
    return self~sqlUnsupported("Multiple NATURAL JOIN clauses are not implemented in one SELECT")

  leftRef = self~parseTableRef(rest~left(naturalPos - 1)~strip)
  rightRef = self~parseTableRef(rest~substr(naturalPos + 14)~strip)
  if leftRef == .nil then return self~sqlParseFailure("Invalid NATURAL JOIN left table reference")
  if rightRef == .nil then return self~sqlParseFailure("Invalid NATURAL JOIN right table reference")

  leftObj = self~engine~table(leftRef["table"])
  rightObj = self~engine~table(rightRef["table"])
  if leftObj == .nil then return self~sqlFailure("Table not found: " || leftRef["table"])
  if rightObj == .nil then return self~sqlFailure("Table not found: " || rightRef["table"])

  common = .array~new
  commonLookup = .table~new
  outputNames = .array~new
  do col over leftObj~definition~columns
    outputNames~append(col~name)
    if rightObj~definition~column(col~name) \== .nil then do
      common~append(col~name)
      commonLookup[col~name~translate] = .true
    end
  end
  do col over rightObj~definition~columns
    if commonLookup[col~name~translate] == .nil then outputNames~append(col~name)
  end

  leftRows = leftObj~readRows
  rightRows = rightObj~readRows
  outRows = .array~new

  if common~items = 0 then do
    do lrow over leftRows
      do rrow over rightRows
        vals = .table~new
        do col over leftObj~definition~columns
          vals[col~name] = lrow[col~name]
        end
        do col over rightObj~definition~columns
          vals[col~name] = rrow[col~name]
        end
        outRows~append(.DatabaseRow~new(vals))
      end
    end
  end
  else do
    buckets = .table~new
    do rrow over rightRows
      k = self~naturalJoinKey(rrow, common)
      if k == .nil then iterate
      arr = buckets[k]
      if arr == .nil then arr = .array~new
      arr~append(rrow)
      buckets[k] = arr
    end

    do lrow over leftRows
      k = self~naturalJoinKey(lrow, common)
      if k == .nil then iterate
      matches = buckets[k]
      if matches == .nil then iterate
      do rrow over matches
        vals = .table~new
        do col over leftObj~definition~columns
          vals[col~name] = lrow[col~name]
        end
        do col over rightObj~definition~columns
          if commonLookup[col~name~translate] == .nil then vals[col~name] = rrow[col~name]
        end
        outRows~append(.DatabaseRow~new(vals))
      end
    end
  end

  definition = .SQLSyntheticDefinition~new("__NATURAL__", outputNames)
  relation = .SQLRelationDefinition~new(definition)

  if whereText \= "" then do
    predicate = .SQLPredicateParser~new~parse(whereText)
    if predicate == .nil then return self~sqlParseFailure("Invalid NATURAL JOIN WHERE predicate")
    if \self~normalizeSinglePredicate(predicate, relation) then return self~sqlParseFailure("Unknown or ambiguous NATURAL JOIN WHERE column")
    filtered = .array~new
    do row over outRows
      if predicate~evaluate(row, definition) == .true then filtered~append(row)
    end
    outRows = filtered
  end

  rs = .DatabaseResult~new(.DatabaseOperationType~SELECT)
  rs~rows = outRows
  rs~affectedRows = outRows~items
  rs~rowsScanned = leftRows~items + rightRows~items
  if common~items = 0 then rs~accessPath = "NATURAL_CROSS_SCAN"
  else rs~accessPath = "NATURAL_HASH_JOIN"

  preOrder = self~resolvedOrderBy(orderBy, relation)
  if preOrder \== .nil then do
    rs = self~applyOrderBy(rs, preOrder)
    if rs~status \= .Error~SUCCESS then return rs
    orderBy = ""
  end

  rs = self~applyProjection(rs, projection, relation)
  if rs~status \= .Error~SUCCESS then return rs
  if distinct then rs = self~applyDistinct(rs)
  return self~applyOrderBy(rs, orderBy)

::method executeInnerJoinChainSelect private
  use arg projection, rest, orderBy, distinct = .false
  restUpper = rest~translate
  wherePos = self~findTopLevelKeyword(rest, " WHERE ")
  if wherePos > 0 then do
    joinText = rest~left(wherePos - 1)~strip
    predicateText = rest~substr(wherePos + 7)~strip
    if predicateText = "" then return self~sqlParseFailure("WHERE requires a predicate")
    expandedSet = self~expandSetSubqueryPredicates(predicateText)
    if expandedSet["error"] \== .nil then return expandedSet["error"]
    predicateText = expandedSet["text"]
    predicate = .SQLPredicateParser~new~parse(predicateText)
  end
  else do
    joinText = rest
    predicate = .nil
  end
  firstPos = joinText~translate~pos(" JOIN ")
  if firstPos = 0 then return self~sqlFailure("JOIN requires joined table")
  baseRef = self~parseTableRef(joinText~left(firstPos - 1)~strip)
  if baseRef == .nil then return self~sqlFailure("Invalid JOIN base table reference")
  baseObj = self~engine~table(baseRef["table"])
  if baseObj == .nil then return self~sqlFailure("Table not found: " || baseRef["table"])
  entries = .array~new
  baseEntry = .table~new
  baseEntry["table"] = baseObj
  baseEntry["definition"] = baseObj~definition
  baseEntry["alias"] = baseRef["alias"]
  entries~append(baseEntry)
  joinSpecs = .array~new
  cursor = firstPos
  do while cursor > 0
    segmentStart = cursor + 6
    remaining = joinText~substr(segmentStart)~strip
    nextRel = remaining~translate~pos(" JOIN ")
    if nextRel > 0 then segment = remaining~left(nextRel - 1)~strip
    else segment = remaining
    onPos = segment~translate~pos(" ON ")
    if onPos = 0 then return self~sqlFailure("JOIN requires ON")
    rightRef = self~parseTableRef(segment~left(onPos - 1)~strip)
    if rightRef == .nil then return self~sqlFailure("Invalid JOIN table reference")
    rightObj = self~engine~table(rightRef["table"])
    if rightObj == .nil then return self~sqlFailure("Table not found: " || rightRef["table"])
    spec = .table~new
    spec["onText"] = segment~substr(onPos + 4)~strip
    spec["entry"] = .table~new
    spec["entry"]["table"] = rightObj
    spec["entry"]["definition"] = rightObj~definition
    spec["entry"]["alias"] = rightRef["alias"]
    entries~append(spec["entry"])
    joinSpecs~append(spec)
    if nextRel = 0 then leave
    cursor = segmentStart - 1 + nextRel
  end
  relation = .SQLAliasRelationDefinition~new(entries)
  rows = .array~new
  if baseEntry["rows"] \== .nil then do
    baseRows = baseEntry["rows"]
    scanned = baseEntry["derivedRowsScanned"]
    if scanned == .nil then scanned = baseRows~items
  end
  else do
    baseRows = baseObj~readRows
    scanned = baseRows~items
  end
  do rawRow over baseRows
    rows~append(self~qualifiedAliasRow(baseEntry, rawRow))
  end
  joinedAliases = .table~new
  joinedAliases[baseEntry["alias"]~translate] = .true
  usedPredicateFallback = .false
  do spec over joinSpecs
    entry = spec["entry"]
    onText = spec["onText"]
    onPredicate = .nil
    if self~findScalarSubqueryOpen(onText) > 0 then connector = self~findAliasJoinConnectorFromText(onText, relation, entry["alias"], joinedAliases)
    else do
      onPredicate = .SQLPredicateParser~new~parse(onText)
      if onPredicate == .nil then return self~sqlParseFailure("Invalid JOIN ON predicate")
      connector = self~findAliasJoinConnector(onPredicate, relation, entry["alias"], joinedAliases)
    end
    rightRows = entry["table"]~readRows
    scanned += rightRows~items
    if connector == .nil then do
      rows = self~extendByInnerPredicateCrossJoin(rows, entry, rightRows, onPredicate, relation, onText)
      usedPredicateFallback = .true
    end
    else rows = self~extendByInnerPredicateJoin(rows, entry, rightRows, connector, onPredicate, relation, onText)
    joinedAliases[entry["alias"]~translate] = .true
  end
  rs = .DatabaseResult~new(.DatabaseOperationType~SELECT)
  rs~rows = rows
  rs~affectedRows = rows~items
  rs~rowsScanned = scanned
  if usedPredicateFallback then rs~accessPath = "INNER_PREDICATE_CHAIN"
  else rs~accessPath = "INNER_HASH_CHAIN"
  if predicate \== .nil then do
    filtered = .array~new
    do row over rs~rows
      if predicate~evaluate(row, relation) == .true then filtered~append(row)
    end
    rs~rows = filtered
    rs~affectedRows = filtered~items
  end
  preOrder = self~resolvedOrderBy(orderBy, relation)
  if preOrder \== .nil then do
    rs = self~applyOrderBy(rs, preOrder)
    if rs~status \= .Error~SUCCESS then return rs
    orderBy = ""
  end
  rs = self~applyProjection(rs, projection, relation)
  if rs~status \= .Error~SUCCESS then return rs
  if distinct then rs = self~applyDistinct(rs)
  return self~applyOrderBy(rs, orderBy)

::method extendByInnerPredicateJoin private
  use arg currentRows, entry, newRows, connector, onPredicate, relation, onText = ""
  leftResolved = relation~resolve(connector~leftReference)
  rightResolved = relation~resolve(connector~rightReference)
  if leftResolved == .nil then return .array~new
  if rightResolved == .nil then return .array~new
  alias = entry["alias"]
  if leftResolved["alias"]~caselessEquals(alias) then do
    newResolved = leftResolved
    existingResolved = rightResolved
  end
  else if rightResolved["alias"]~caselessEquals(alias) then do
    newResolved = rightResolved
    existingResolved = leftResolved
  end
  else return .array~new
  /* dev17: a CHAR or a Db2 VARCHAR is joined without the blanks at its end */
  blankFree = self~blankFreeColumn(newResolved["column"]) | self~blankFreeColumn(existingResolved["column"])
  caseFree = self~caseFreeColumn(newResolved["column"]) | self~caseFreeColumn(existingResolved["column"])
  buckets = .table~new
  do rawRow over newRows
    value = rawRow[newResolved["sourceColumn"]]
    if value == .nil then iterate
    key = value~string
    if blankFree then key = key~strip("T")
    if caseFree then key = key~upper
    arr = buckets[key]
    if arr == .nil then arr = .array~new
    arr~append(rawRow)
    buckets[key] = arr
  end
  out = .array~new
  do current over currentRows
    value = current[existingResolved["physicalName"]]
    if value == .nil then iterate
    key = value~string
    if blankFree then key = key~strip("T")
    if caseFree then key = key~upper
    matches = buckets[key]
    if matches == .nil then iterate
    do rawRow over matches
      values = current~values~copy
      do col over entry["definition"]~columns
        values[alias || "." || col~name] = rawRow[col~name]
      end
      combined = .DatabaseRow~new(values)
      candidatePredicate = onPredicate
      if candidatePredicate == .nil then do
        bound = self~bindScalarSubqueries(onText, combined, relation)
        if bound == .nil then iterate
        candidatePredicate = .SQLPredicateParser~new~parse(bound)
        if candidatePredicate == .nil then iterate
      end
      if candidatePredicate~evaluate(combined, relation) == .true then out~append(combined)
    end
  end
  return out

::method extendByInnerPredicateCrossJoin private
  use arg currentRows, entry, newRows, onPredicate, relation, onText = ""
  out = .array~new
  alias = entry["alias"]
  do current over currentRows
    do rawRow over newRows
      values = current~values~copy
      do col over entry["definition"]~columns
        values[alias || "." || col~name] = rawRow[col~name]
      end
      combined = .DatabaseRow~new(values)
      candidatePredicate = onPredicate
      if candidatePredicate == .nil then do
        bound = self~bindScalarSubqueries(onText, combined, relation)
        if bound == .nil then iterate
        candidatePredicate = .SQLPredicateParser~new~parse(bound)
        if candidatePredicate == .nil then iterate
      end
      if candidatePredicate~evaluate(combined, relation) == .true then out~append(combined)
    end
  end
  return out

::method executeRightJoinSelect private
  use arg projection, rest, orderBy, distinct = .false
  restUpper = rest~translate
  wherePos = restUpper~pos(" WHERE ")
  if wherePos > 0 then do
    joinText = rest~left(wherePos - 1)~strip
    whereText = rest~substr(wherePos)~strip
  end
  else do
    joinText = rest
    whereText = ""
  end
  joinPos = joinText~translate~pos(" RIGHT JOIN ")
  if joinPos = 0 then return self~sqlFailure("RIGHT JOIN requires joined table")
  leftText = joinText~left(joinPos - 1)~strip
  afterJoin = joinText~substr(joinPos + 12)~strip
  onPos = afterJoin~translate~pos(" ON ")
  if onPos = 0 then return self~sqlFailure("RIGHT JOIN requires ON")
  rightText = afterJoin~left(onPos - 1)~strip
  onText = afterJoin~substr(onPos + 4)~strip
  rewritten = rightText || " LEFT JOIN " || leftText || " ON " || onText
  if whereText \= "" then rewritten = rewritten || " " || whereText
  rs = self~executeLeftJoinSelect(projection, rewritten, orderBy, distinct)
  if rs~status = .Error~SUCCESS then rs~accessPath = "RIGHT_HASH_CHAIN"
  return rs

::method executeFullJoinSelect private
  use arg projection, rest, orderBy, distinct = .false
  restUpper = rest~translate
  wherePos = restUpper~pos(" WHERE ")
  if wherePos > 0 then do
    joinText = rest~left(wherePos - 1)~strip
    predicateText = rest~substr(wherePos + 7)~strip
    if predicateText = "" then return self~sqlParseFailure("WHERE requires a predicate")
    expandedSet = self~expandSetSubqueryPredicates(predicateText)
    if expandedSet["error"] \== .nil then return expandedSet["error"]
    predicate = .SQLPredicateParser~new~parse(expandedSet["text"])
  end
  else do
    joinText = rest
    predicate = .nil
  end

  joinPos = joinText~translate~pos(" FULL JOIN ")
  if joinPos = 0 then return self~sqlFailure("FULL JOIN requires joined table")
  leftRef = self~parseTableRef(joinText~left(joinPos - 1)~strip)
  if leftRef == .nil then return self~sqlFailure("Invalid FULL JOIN left table reference")
  afterJoin = joinText~substr(joinPos + 11)~strip
  onPos = afterJoin~translate~pos(" ON ")
  if onPos = 0 then return self~sqlFailure("FULL JOIN requires ON")
  rightRef = self~parseTableRef(afterJoin~left(onPos - 1)~strip)
  if rightRef == .nil then return self~sqlFailure("Invalid FULL JOIN right table reference")
  onText = afterJoin~substr(onPos + 4)~strip

  leftObj = self~engine~table(leftRef["table"])
  rightObj = self~engine~table(rightRef["table"])
  if leftObj == .nil then return self~sqlFailure("Table not found: " || leftRef["table"])
  if rightObj == .nil then return self~sqlFailure("Table not found: " || rightRef["table"])

  entries = .array~new
  leftEntry = .table~new
  leftEntry["table"] = leftObj
  leftEntry["definition"] = leftObj~definition
  leftEntry["alias"] = leftRef["alias"]
  rightEntry = .table~new
  rightEntry["table"] = rightObj
  rightEntry["definition"] = rightObj~definition
  rightEntry["alias"] = rightRef["alias"]
  entries~append(leftEntry)
  entries~append(rightEntry)
  relation = .SQLAliasRelationDefinition~new(entries)
  onPredicate = .SQLPredicateParser~new~parse(onText)

  leftRows = leftObj~readRows
  rightRows = rightObj~readRows
  matchedRight = .table~new
  out = .array~new

  do leftRaw over leftRows
    leftQualified = self~qualifiedAliasRow(leftEntry, leftRaw)
    matchedLeft = .false
    rightIndex = 0
    do rightRaw over rightRows
      rightIndex += 1
      values = leftQualified~values~copy
      do col over rightEntry["definition"]~columns
        values[rightEntry["alias"] || "." || col~name] = rightRaw[col~name]
      end
      combined = .DatabaseRow~new(values)
      if onPredicate~evaluate(combined, relation) == .true then do
        out~append(combined)
        matchedLeft = .true
        matchedRight[rightIndex] = .true
      end
    end
    if \matchedLeft then do
      values = leftQualified~values~copy
      do col over rightEntry["definition"]~columns
        values[rightEntry["alias"] || "." || col~name] = .nil
      end
      out~append(.DatabaseRow~new(values))
    end
  end

  rightIndex = 0
  do rightRaw over rightRows
    rightIndex += 1
    if matchedRight[rightIndex] \== .nil then iterate
    values = .table~new
    do col over leftEntry["definition"]~columns
      values[leftEntry["alias"] || "." || col~name] = .nil
    end
    do col over rightEntry["definition"]~columns
      values[rightEntry["alias"] || "." || col~name] = rightRaw[col~name]
    end
    out~append(.DatabaseRow~new(values))
  end

  rs = .DatabaseResult~new(.DatabaseOperationType~SELECT)
  rs~rows = out
  rs~affectedRows = out~items
  rs~rowsScanned = leftRows~items + rightRows~items
  rs~accessPath = "FULL_OUTER_NESTED_LOOP"

  if predicate \== .nil then do
    filtered = .array~new
    do row over rs~rows
      if predicate~evaluate(row, relation) == .true then filtered~append(row)
    end
    rs~rows = filtered
    rs~affectedRows = filtered~items
  end

  preOrder = self~resolvedOrderBy(orderBy, relation)
  if preOrder \== .nil then do
    rs = self~applyOrderBy(rs, preOrder)
    if rs~status \= .Error~SUCCESS then return rs
    orderBy = ""
  end
  else if orderBy \= "" then do
    rs = self~applyExpressionOrderBy(rs, orderBy, relation)
    if rs~status \= .Error~SUCCESS then return rs
    orderBy = ""
  end
  rs = self~applyProjection(rs, projection, relation)
  if rs~status \= .Error~SUCCESS then return rs
  if distinct then rs = self~applyDistinct(rs)
  return self~applyOrderBy(rs, orderBy)

::method buildValuesTableSource private
  use arg sourceText
  text = sourceText~strip
  if text~left(1) \= "(" then return .nil
  closePos = self~matchingParen(text, 1)
  if closePos = 0 then return .nil
  inner = text~substr(2, closePos - 2)~strip
  if \inner~translate~startsWith("VALUES ") then return .nil

  tail = text~substr(closePos + 1)~strip
  if tail~translate~startsWith("AS ") then tail = tail~substr(4)~strip
  aliasOpen = tail~pos("(")
  if aliasOpen = 0 then return .nil
  aliasClose = self~matchingParen(tail, aliasOpen)
  if aliasClose \= tail~length then return .nil
  alias = tail~left(aliasOpen - 1)~strip
  if alias = "" | alias~space~words \= 1 then return .nil
  columnText = tail~substr(aliasOpen + 1, aliasClose - aliasOpen - 1)
  names = self~trimmedList(columnText)
  if names~items = 0 then return .nil

  tuplesText = inner~substr(8)~strip
  tupleTexts = self~splitList(tuplesText)
  rawRows = .array~new
  do tupleText over tupleTexts
    tuple = tupleText~strip
    if tuple~left(1) \= "(" then return .nil
    tupleClose = self~matchingParen(tuple, 1)
    if tupleClose \= tuple~length then return .nil
    values = self~splitList(tuple~substr(2, tuple~length - 2))
    if values~items \= names~items then return .nil
    rowValues = .table~new
    do i = 1 to names~items
      rowValues[names[i]] = self~literal(values[i]~strip)
    end
    rawRows~append(.DatabaseRow~new(rowValues))
  end

  out = .table~new
  out["alias"] = alias
  out["definition"] = .SQLVirtualDefinition~new(alias, names)
  out["rows"] = rawRows
  out["rowsScanned"] = rawRows~items
  return out

::method executeLeftJoinSelect private
  use arg projection, rest, orderBy, distinct = .false
  restUpper = rest~translate
  wherePos = restUpper~pos(" WHERE ")
  if wherePos > 0 then do
    joinText = rest~left(wherePos - 1)~strip
    predicateText = rest~substr(wherePos + 7)~strip
    if predicateText = "" then return self~sqlParseFailure("WHERE requires a predicate")
    expandedSet = self~expandSetSubqueryPredicates(predicateText)
    if expandedSet["error"] \== .nil then return expandedSet["error"]
    predicateText = expandedSet["text"]
    predicate = .SQLPredicateParser~new~parse(predicateText)
  end
  else do
    joinText = rest
    predicate = .nil
  end

  firstPos = self~findTopLevelKeyword(joinText, " LEFT JOIN ")
  if firstPos = 0 then return self~sqlFailure("LEFT JOIN requires joined table")
  baseText = joinText~left(firstPos - 1)~strip

  entries = .array~new
  baseEntry = .table~new
  if baseText~left(1) = "(" then do
    valuesSource = self~buildValuesTableSource(baseText)
    if valuesSource == .nil then return self~sqlFailure("Invalid LEFT JOIN base table reference")
    baseObj = .nil
    baseEntry["table"] = .nil
    baseEntry["definition"] = valuesSource["definition"]
    baseEntry["alias"] = valuesSource["alias"]
    baseEntry["rows"] = valuesSource["rows"]
    baseEntry["derivedRowsScanned"] = valuesSource["rowsScanned"]
  end
  else do
    baseRef = self~parseTableRef(baseText)
    if baseRef == .nil then return self~sqlFailure("Invalid LEFT JOIN base table reference")
    baseObj = self~engine~table(baseRef["table"])
    if baseObj == .nil then return self~sqlFailure("Table not found: " || baseRef["table"])
    baseEntry["table"] = baseObj
    baseEntry["definition"] = baseObj~definition
    baseEntry["alias"] = baseRef["alias"]
  end
  entries~append(baseEntry)

  joinSpecs = .array~new
  cursor = firstPos
  do while cursor > 0
    segmentStart = cursor + 11
    remaining = joinText~substr(segmentStart)~strip
    nextRel = remaining~translate~pos(" LEFT JOIN ")
    if nextRel > 0 then segment = remaining~left(nextRel - 1)~strip
    else segment = remaining
    onPos = segment~translate~pos(" ON ")
    if onPos = 0 then return self~sqlFailure("LEFT JOIN requires ON")
    rightText = segment~left(onPos - 1)~strip
    spec = .table~new
    spec["onText"] = segment~substr(onPos + 4)~strip
    spec["entry"] = .table~new
    if rightText~left(1) = "(" then do
      valuesSource = self~buildValuesTableSource(rightText)
      if valuesSource \== .nil then do
        spec["entry"]["table"] = .nil
        spec["entry"]["definition"] = valuesSource["definition"]
        spec["entry"]["alias"] = valuesSource["alias"]
        spec["entry"]["rows"] = valuesSource["rows"]
        spec["entry"]["derivedRowsScanned"] = valuesSource["rowsScanned"]
      end
      else do
        derived = self~buildDerivedAggregateSource(rightText)
        if derived == .nil then return self~sqlFailure("Invalid LEFT JOIN derived table reference")
        drel = derived["relation"]
        names = drel~names
        alias = drel~alias
        definition = .SQLVirtualDefinition~new(alias, names)
        rawRows = .array~new
        do drow over derived["rows"]
          vals = .table~new
          do n over names
            vals[n] = drow[alias || "." || n]
          end
          rawRows~append(.DatabaseRow~new(vals))
        end
        spec["entry"]["table"] = .nil
        spec["entry"]["definition"] = definition
        spec["entry"]["alias"] = alias
        spec["entry"]["rows"] = rawRows
        spec["entry"]["derivedRowsScanned"] = derived["rowsScanned"]
      end
    end
    else do
      rightRef = self~parseTableRef(rightText)
      if rightRef == .nil then return self~sqlFailure("Invalid LEFT JOIN table reference")
      rightObj = self~engine~table(rightRef["table"])
      if rightObj == .nil then return self~sqlFailure("Table not found: " || rightRef["table"])
      spec["entry"]["table"] = rightObj
      spec["entry"]["definition"] = rightObj~definition
      spec["entry"]["alias"] = rightRef["alias"]
    end
    entries~append(spec["entry"])
    joinSpecs~append(spec)
    if nextRel = 0 then leave
    cursor = segmentStart - 1 + nextRel
  end

  relation = .SQLAliasRelationDefinition~new(entries)
  rows = .array~new
  if baseEntry["rows"] \== .nil then do
    baseRows = baseEntry["rows"]
    scanned = baseEntry["derivedRowsScanned"]
    if scanned == .nil then scanned = baseRows~items
  end
  else do
    baseRows = baseObj~readRows
    scanned = baseRows~items
  end
  do rawRow over baseRows
    rows~append(self~qualifiedAliasRow(baseEntry, rawRow))
  end

  joinedAliases = .table~new
  joinedAliases[baseEntry["alias"]~translate] = .true
  do spec over joinSpecs
    entry = spec["entry"]
    onPredicate = .SQLPredicateParser~new~parse(spec["onText"])
    connector = self~findAliasJoinConnector(onPredicate, relation, entry["alias"], joinedAliases)
    if connector == .nil then return self~sqlUnsupported("LEFT JOIN ON requires an equality connector to the joined relation")
    if entry["rows"] \== .nil then do
      rightRows = entry["rows"]
      extraScanned = entry["derivedRowsScanned"]
      if extraScanned == .nil then extraScanned = rightRows~items
      scanned += extraScanned
    end
    else do
      rightRows = entry["table"]~readRows
      scanned += rightRows~items
    end
    rows = self~extendByLeftPredicateJoin(rows, entry, rightRows, connector, onPredicate, relation)
    joinedAliases[entry["alias"]~translate] = .true
  end

  rs = .DatabaseResult~new(.DatabaseOperationType~SELECT)
  rs~rows = rows
  rs~affectedRows = rows~items
  rs~rowsScanned = scanned
  rs~accessPath = "LEFT_HASH_CHAIN"

  if predicate \== .nil then do
    filtered = .array~new
    do row over rs~rows
      if predicate~evaluate(row, relation) == .true then filtered~append(row)
    end
    rs~rows = filtered
    rs~affectedRows = filtered~items
  end
  preOrder = self~resolvedOrderBy(orderBy, relation)
  if preOrder \== .nil then do
    rs = self~applyOrderBy(rs, preOrder)
    if rs~status \= .Error~SUCCESS then return rs
    orderBy = ""
  end
  rs = self~applyProjection(rs, projection, relation)
  if rs~status \= .Error~SUCCESS then return rs
  if distinct then rs = self~applyDistinct(rs)
  return self~applyOrderBy(rs, orderBy)

::method qualifiedAliasRow private
  use arg entry, rawRow
  values = .table~new
  alias = entry["alias"]
  do col over entry["definition"]~columns
    values[alias || "." || col~name] = rawRow[col~name]
  end
  return .DatabaseRow~new(values)

::method caseFreeColumn private
  use arg column
  if column == .nil then return .false
  if \column~hasMethod("CASELESS") then return .false
  return column~caseless == .true

::method blankFreeColumn private
  use arg column
  if column == .nil then return .false
  if \column~hasMethod("PADDED") then return .false
  return column~fixed == .true | column~padded == .true

::method extendByLeftPredicateJoin private
  use arg currentRows, entry, newRows, connector, onPredicate, relation
  leftResolved = relation~resolve(connector~leftReference)
  rightResolved = relation~resolve(connector~rightReference)
  if leftResolved == .nil then return currentRows
  if rightResolved == .nil then return currentRows
  alias = entry["alias"]
  newResolved = .nil
  existingResolved = .nil
  if leftResolved["alias"]~caselessEquals(alias) then do
    newResolved = leftResolved
    existingResolved = rightResolved
  end
  else if rightResolved["alias"]~caselessEquals(alias) then do
    newResolved = rightResolved
    existingResolved = leftResolved
  end
  else return currentRows

  /* dev17: a CHAR or a Db2 VARCHAR is joined without the blanks at its end */
  blankFree = self~blankFreeColumn(newResolved["column"]) | self~blankFreeColumn(existingResolved["column"])
  caseFree = self~caseFreeColumn(newResolved["column"]) | self~caseFreeColumn(existingResolved["column"])
  buckets = .table~new
  do rawRow over newRows
    value = rawRow[newResolved["sourceColumn"]]
    if value == .nil then iterate
    key = value~string
    if blankFree then key = key~strip("T")
    if caseFree then key = key~upper
    arr = buckets[key]
    if arr == .nil then arr = .array~new
    arr~append(rawRow)
    buckets[key] = arr
  end

  out = .array~new
  do current over currentRows
    value = current[existingResolved["physicalName"]]
    matches = .nil
    if value \== .nil then do
      key = value~string
      if blankFree then key = key~strip("T")
    if caseFree then key = key~upper
      matches = buckets[key]
    end
    matched = .false
    if matches \== .nil then do rawRow over matches
      values = current~values~copy
      do col over entry["definition"]~columns
        values[alias || "." || col~name] = rawRow[col~name]
      end
      combined = .DatabaseRow~new(values)
      if onPredicate~evaluate(combined, relation) == .true then do
        out~append(combined)
        matched = .true
      end
    end
    if \matched then do
      values = current~values~copy
      do col over entry["definition"]~columns
        values[alias || "." || col~name] = .nil
      end
      out~append(.DatabaseRow~new(values))
    end
  end
  return out

::method findAliasJoinConnectorFromText private
  use arg predicateText, relation, newAlias, joinedAliases
  remaining = predicateText~strip
  do while remaining \= ""
    andPos = self~findTopLevelKeyword(" " || remaining || " ", " AND ")
    if andPos > 0 then do
      padded = " " || remaining || " "
      clause = padded~left(andPos - 1)~strip
      remaining = padded~substr(andPos + 5)~strip
    end
    else do
      clause = remaining
      remaining = ""
    end
    if self~findScalarSubqueryOpen(clause) > 0 then iterate
    pred = .SQLPredicateParser~new~parse(clause)
    if pred == .nil then iterate
    connector = self~findAliasJoinConnector(pred, relation, newAlias, joinedAliases)
    if connector \== .nil then return connector
  end
  return .nil

::method findAliasJoinConnector private
  use arg predicate, relation, newAlias, joinedAliases
  predicates = self~flattenAndPredicates(predicate)
  do pred over predicates
    if \pred~isA(.SQLColumnComparisonPredicate) then iterate
    if pred~operator \= "=" then iterate
    leftResolved = relation~resolve(pred~leftReference)
    rightResolved = relation~resolve(pred~rightReference)
    if leftResolved == .nil then iterate
    if rightResolved == .nil then iterate
    leftIsNew = leftResolved["alias"]~caselessEquals(newAlias)
    rightIsNew = rightResolved["alias"]~caselessEquals(newAlias)
    if leftIsNew then do
      if joinedAliases[rightResolved["alias"]~translate] \== .nil then return pred
    end
    if rightIsNew then do
      if joinedAliases[leftResolved["alias"]~translate] \== .nil then return pred
    end
  end
  return .nil

::method executeCrossJoinSelect private
  use arg projection, rest, orderBy, distinct = .false
  restUpper = rest~translate
  wherePos = restUpper~pos(" WHERE ")
  if wherePos = 0 then do
    refsText = rest
    predicate = .nil
  end
  else do
    refsText = rest~left(wherePos - 1)~strip
    predicateText = rest~substr(wherePos + 7)~strip
    if predicateText = "" then return self~sqlParseFailure("WHERE requires a predicate")
    if self~findScalarSubqueryOpen(predicateText) > 0 then predicate = .nil
    else predicate = .SQLPredicateParser~new~parse(predicateText)
  end
  refTexts = self~splitList(refsText)
  if refTexts~items < 2 then return self~sqlFailure("Cross join requires at least two tables")

  entries = .array~new
  do refText over refTexts
    ref = self~parseTableRef(refText)
    if ref == .nil then return self~sqlFailure("Invalid cross-join table reference")
    obj = self~engine~table(ref["table"])
    if obj == .nil then return self~sqlFailure("Table not found: " || ref["table"])
    entry = .table~new
    entry["table"] = obj
    entry["definition"] = obj~definition
    entry["alias"] = ref["alias"]
    entries~append(entry)
  end
  relation = .SQLMultiRelationDefinition~new(entries)

  -- Retain the optimized two-table path introduced in v0.7 when possible.
  if entries~items = 2 then do
    prefilter = .nil
    if predicate \== .nil then prefilter = self~simpleMultiPrefilter(predicate, relation, entries)
    if prefilter \== .nil then do
      queryResult = self~engine~selectCrossJoinWithSidePredicate(entries[1]["table"]~definition~name, entries[2]["table"]~definition~name, prefilter["side"], prefilter["predicate"])
      if queryResult~status = .Error~SUCCESS then queryResult~accessPath = "CROSS_PREFILTER_" || prefilter["side"] || "_" || queryResult~accessPath~substr(queryResult~accessPath~lastPos("_") + 1)
    end
    else queryResult = self~engine~selectCrossJoin(entries[1]["table"]~definition~name, entries[2]["table"]~definition~name)
  end
  else queryResult = self~executeMultiCommaJoin(entries, relation, predicate)
  if queryResult~status \= .Error~SUCCESS then return queryResult

  if wherePos > 0 then do
    filteredRows = .array~new
    do row over queryResult~rows
      rowPredicate = predicate
      if self~findScalarSubqueryOpen(predicateText) > 0 then do
        bound = self~bindScalarSubqueries(predicateText, row, relation)
        if bound == .nil then return self~sqlUnsupported("Scalar subquery in cross-join WHERE could not be evaluated")
        rowPredicate = .SQLPredicateParser~new~parse(bound)
        if rowPredicate == .nil then return self~sqlParseFailure("Invalid cross-join WHERE predicate")
      end
      if rowPredicate~evaluate(row, relation) == .true then filteredRows~append(row)
    end
    queryResult~rows = filteredRows
    queryResult~affectedRows = filteredRows~items
  end
  queryResult = self~applyProjection(queryResult, projection, relation)
  if queryResult~status \= .Error~SUCCESS then return queryResult
  if distinct then queryResult = self~applyDistinct(queryResult)
  return self~applyOrderBy(queryResult, orderBy)

::method executeMultiCommaJoin private
  use arg entries, relation, predicate
  rs = .DatabaseResult~new(.DatabaseOperationType~SELECT)
  predicates = self~flattenAndPredicates(predicate)
  first = entries[1]
  rows = .array~new
  firstRows = first["table"]~readRows
  do rawRow over firstRows
    rows~append(self~qualifiedSingleRow(first["table"], rawRow))
  end
  scanned = firstRows~items
  joinedNames = .table~new
  joinedNames[first["table"]~definition~name] = .true

  do i = 2 to entries~items
    entry = entries[i]
    tableObj = entry["table"]
    newRows = tableObj~readRows
    scanned += newRows~items
    connector = self~findConnectorPredicate(predicates, relation, tableObj~definition~name, joinedNames)
    if connector == .nil then rows = self~extendByCrossProduct(rows, tableObj, newRows)
    else rows = self~extendByEqualityJoin(rows, tableObj, newRows, connector, relation)
    joinedNames[tableObj~definition~name] = .true
  end
  rs~rows = rows
  rs~affectedRows = rows~items
  rs~accessPath = "MULTI_COMMA_EQUIJOIN"
  rs~rowsScanned = scanned
  return rs

::method qualifiedSingleRow private
  use arg tableObj, rawRow
  values = .table~new
  tableName = tableObj~definition~name
  do col over tableObj~definition~columns
    values[tableName || "." || col~name] = rawRow[col~name]
  end
  return .DatabaseRow~new(values)

::method extendByCrossProduct private
  use arg currentRows, tableObj, newRows
  out = .array~new
  tableName = tableObj~definition~name
  do current over currentRows
    do newRow over newRows
      values = current~values~copy
      do col over tableObj~definition~columns
        values[tableName || "." || col~name] = newRow[col~name]
      end
      out~append(.DatabaseRow~new(values))
    end
  end
  return out

::method extendByEqualityJoin private
  use arg currentRows, tableObj, newRows, connector, relation
  leftResolved = relation~resolve(connector~leftReference)
  rightResolved = relation~resolve(connector~rightReference)
  newName = tableObj~definition~name
  if leftResolved["tableName"] = newName then do
    newResolved = leftResolved
    existingResolved = rightResolved
  end
  else do
    newResolved = rightResolved
    existingResolved = leftResolved
  end
  buckets = .table~new
  do rawRow over newRows
    value = rawRow[newResolved["sourceColumn"]]
    if value == .nil then iterate
    key = value~string
    arr = buckets[key]
    if arr == .nil then arr = .array~new
    arr~append(rawRow)
    buckets[key] = arr
  end
  out = .array~new
  do current over currentRows
    value = current[existingResolved["physicalName"]]
    if value == .nil then iterate
    matches = buckets[value~string]
    if matches == .nil then iterate
    do rawRow over matches
      values = current~values~copy
      do col over tableObj~definition~columns
        values[newName || "." || col~name] = rawRow[col~name]
      end
      out~append(.DatabaseRow~new(values))
    end
  end
  return out

::method findConnectorPredicate private
  use arg predicates, relation, newTableName, joinedNames
  do pred over predicates
    if \pred~isA(.SQLColumnComparisonPredicate) then iterate
    if pred~operator \= "=" then iterate
    leftResolved = relation~resolve(pred~leftReference)
    rightResolved = relation~resolve(pred~rightReference)
    if leftResolved == .nil then iterate
    if rightResolved == .nil then iterate
    if leftResolved["tableName"] = newTableName then do
      if joinedNames[rightResolved["tableName"]] \== .nil then return pred
    end
    if rightResolved["tableName"] = newTableName then do
      if joinedNames[leftResolved["tableName"]] \== .nil then return pred
    end
  end
  return .nil

::method flattenAndPredicates private
  use arg predicate
  out = .array~new
  if predicate == .nil then return out
  if predicate~isA(.SQLLogicalPredicate) then do
    if predicate~operator = "AND" then do
      left = self~flattenAndPredicates(predicate~left)
      right = self~flattenAndPredicates(predicate~right)
      do item over left
        out~append(item)
      end
      do item over right
        out~append(item)
      end
      return out
    end
  end
  out~append(predicate)
  return out

::method simpleMultiPrefilter private
  use arg predicate, relation, entries
  if \predicate~isA(.SQLComparisonPredicate) then return .nil
  if predicate~operator \= "=" then return .nil
  resolved = relation~resolve(predicate~column)
  if resolved == .nil then return .nil
  sidePredicate = .SQLComparisonPredicate~new(resolved["sourceColumn"], predicate~operator, predicate~value)
  out = .table~new
  if resolved["tableName"] = entries[1]["table"]~definition~name then out["side"] = "LEFT"
  else if resolved["tableName"] = entries[2]["table"]~definition~name then out["side"] = "RIGHT"
  else return .nil
  out["predicate"] = sidePredicate
  return out

::method applyDistinct private
  use arg queryResult
  seen = .table~new
  out = .array~new
  do row over queryResult~rows
    sig = self~rowSignature(row)
    if seen[sig] \== .nil then iterate
    seen[sig] = .true
    out~append(row)
  end
  queryResult~rows = out
  queryResult~affectedRows = out~items
  return queryResult

::method rowSignature private
  use arg row
  keys = .array~new
  do key over row~values
    keys~append(key~string)
  end
  if keys~items > 1 then keys~sort
  sig = ""
  do key over keys
    value = row[key]
    if value == .nil then valueText = "<NULL>"
    else valueText = value~string
    sig ||= key~length || ":" || key || "=" || valueText~length || ":" || valueText || "1E"x
  end
  return sig

::method resolvedOrderBy private
  use arg orderBy, relation
  if orderBy = "" then return .nil
  specs = self~splitList(orderBy)
  translated = .array~new
  do specText over specs
    words = specText~strip~space~makeArray(" ")
    if words~items < 1 then return .nil
    if words~items > 4 then return .nil
    resolved = relation~resolve(words[1])
    if resolved == .nil then return .nil
    item = resolved["physicalName"]
    i = 2
    if i <= words~items then do
      dir = words[i]~translate
      if dir = "ASC" | dir = "DESC" then do
        item ||= " " || dir
        i += 1
      end
    end
    if i <= words~items then do
      if words[i]~translate \= "NULLS" then return .nil
      if i + 1 > words~items then return .nil
      nullDir = words[i + 1]~translate
      if nullDir \= "FIRST" & nullDir \= "LAST" then return .nil
      item ||= " NULLS " || nullDir
      i += 2
    end
    if i <= words~items then return .nil
    translated~append(item)
  end
  return self~joinArray(translated, ", ")

::method joinArray private
  use arg items, separator
  out = ""
  first = .true
  do item over items
    if first then first = .false
    else out ||= separator
    out ||= item
  end
  return out

::method parseOrderExpressionSpec private
  use arg specText
  text = specText~strip
  upper = text~translate
  direction = "ASC"
  if upper~endsWith(" DESC") then do
    direction = "DESC"
    text = text~left(text~length - 5)~strip
  end
  else if upper~endsWith(" ASC") then do
    text = text~left(text~length - 4)~strip
  end
  if text = "" then return .nil
  out = .table~new
  out["expression"] = text
  out["direction"] = direction
  return out

::method expandOrderByProjectionAliases private
  use arg orderBy, projection
  if orderBy = "" then return orderBy
  aliases = .table~new
  do item over self~splitList(projection)
    spec = self~parseProjectionSpec(item)
    if spec == .nil then iterate
    alias = spec["alias"]
    if alias \= "" then aliases[alias~translate] = "(" || spec["expression"] || ")"
  end
  if aliases~items = 0 then return orderBy
  out = ""; quote = ""; i = 1
  do while i <= orderBy~length
    ch = orderBy~substr(i,1)
    if quote \= "" then do
      out ||= ch
      if ch = quote then do
        if i < orderBy~length then do
          if orderBy~substr(i+1,1) = quote then do; out ||= quote; i += 1; end
          else quote = ""
        end
        else quote = ""
      end
      i += 1; iterate
    end
    if ch = "'" | ch = '"' then do; quote = ch; out ||= ch; i += 1; iterate; end
    if datatype(ch, "A") | ch = "_" then do
      start = i
      do while i <= orderBy~length
        c = orderBy~substr(i,1)
        if \datatype(c, "A") & \datatype(c, "N") & c \= "_" then leave
        i += 1
      end
      token = orderBy~substr(start, i-start)
      prev = ""; next = ""
      if start > 1 then prev = orderBy~substr(start-1,1)
      if i <= orderBy~length then next = orderBy~substr(i,1)
      repl = aliases[token~translate]
      if repl \== .nil & prev \= "." & next \= "." then out ||= repl
      else out ||= token
      iterate
    end
    out ||= ch; i += 1
  end
  return out

::method applyExpressionOrderBy private
  use arg queryResult, orderBy, relation
  if orderBy = "" then return queryResult
  specs = .array~new
  do specText over self~splitList(orderBy)
    spec = self~parseOrderExpressionSpec(specText)
    if spec == .nil then return self~sqlParseFailure("Invalid ORDER BY")
    if queryResult~rows~items > 0 then do
      probe = self~evaluateProjectionExpression(spec["expression"], queryResult~rows[1], relation)
      if \probe["ok"] then return self~sqlUnsupported("ORDER BY expression is not implemented: " || spec["expression"])
    end
    specs~append(spec)
  end
  rows = queryResult~rows
  if rows~items < 2 then return queryResult
  i = 2
  do while i <= rows~items
    current = rows[i]
    j = i - 1
    do while j >= 1
      if self~compareExpressionOrderRows(rows[j], current, specs, relation) <= 0 then leave
      rows[j + 1] = rows[j]
      j -= 1
    end
    rows[j + 1] = current
    i += 1
  end
  queryResult~rows = rows
  return queryResult

::method compareExpressionOrderRows private
  use arg leftRow, rightRow, specs, relation
  do spec over specs
    leftValue = self~evaluateProjectionExpression(spec["expression"], leftRow, relation)
    rightValue = self~evaluateProjectionExpression(spec["expression"], rightRow, relation)
    if \leftValue["ok"] | \rightValue["ok"] then return 0
    lv = leftValue["value"]
    rv = rightValue["value"]
    cmp = self~compareScalarValues(lv, rv)
    if spec["direction"] = "DESC" then cmp = 0 - cmp
    if cmp \= 0 then return cmp
  end
  return 0

::method compareScalarValues private
  use arg lv, rv
  if lv == .nil then do
    if rv == .nil then return 0
    return -1
  end
  if rv == .nil then return 1
  if .NoSQLUnicodeSupport~isUnicodeValue(lv) then return .NoSQLUnicodeSupport~compareValues(lv, rv)
  if .NoSQLUnicodeSupport~isUnicodeValue(rv) then return .NoSQLUnicodeSupport~compareValues(lv, rv)
  ls = lv~string
  rs = rv~string
  if self~unsure(ls, rs) then self~unsureOrder = .true
  if datatype(ls, "N") then do
    if datatype(rs, "N") then do
      if (ls < rs) \= (ls << rs) then self~unsureOrder = .true
      if ls < rs then return -1
      if ls > rs then return 1
      return 0
    end
  end
  if ls << rs then return -1
  if ls >> rs then return 1
  return 0

::method applyOrderBy private
  use arg queryResult, orderBy, sortBound = .nil
  if orderBy = "" then return queryResult
  rows = queryResult~rows
  compiled = self~compileOrderSpecs(orderBy, rows)
  if compiled["error"] \== .nil then return compiled["error"]
  specs = compiled["specs"]
  if rows~items < 2 then return queryResult

  if sortBound \== .nil then do
    if sortBound <= 0 then do
      queryResult~rows = .array~new
      return queryResult
    end
    if sortBound < rows~items then rows = self~boundedTopRows(rows, specs, sortBound)
    else rows = self~mergeSortRows(rows, specs)
  end
  else rows = self~mergeSortRows(rows, specs)

  queryResult~rows = rows
  return queryResult

::method compileOrderSpecs private
  use arg orderBy, rows
  out = .table~new
  out["error"] = .nil
  specs = .array~new
  requestedSpecs = self~splitList(orderBy)

  do specText over requestedSpecs
    words = specText~strip~space~makeArray(" ")
    if words~items < 1 then do
      out["error"] = self~sqlFailure("Invalid ORDER BY")
      return out
    end
    if words~items > 4 then do
      out["error"] = self~sqlUnsupported("ORDER BY expressions are not implemented")
      return out
    end

    direction = "ASC"
    nullOrdering = ""
    wi = 2
    if wi <= words~items then do
      maybeDirection = words[wi]~translate
      if maybeDirection = "ASC" | maybeDirection = "DESC" then do
        direction = maybeDirection
        wi += 1
      end
    end
    if wi <= words~items then do
      if words[wi]~translate \= "NULLS" then do
        out["error"] = self~sqlFailure("Invalid ORDER BY modifier")
        return out
      end
      if wi + 1 > words~items then do
        out["error"] = self~sqlFailure("NULLS requires FIRST or LAST")
        return out
      end
      nullOrdering = words[wi + 1]~translate
      if nullOrdering \= "FIRST" & nullOrdering \= "LAST" then do
        out["error"] = self~sqlFailure("NULLS requires FIRST or LAST")
        return out
      end
      wi += 2
    end
    if wi <= words~items then do
      out["error"] = self~sqlUnsupported("ORDER BY expressions are not implemented")
      return out
    end

    resolvedName = words[1]
    if rows~items > 0 then do
      if \rows[1]~values~hasIndex(resolvedName) then do
        found = ""
        do key over rows[1]~values~allIndexes
          candidate = key~string
          dot = candidate~lastPos(".")
          if dot > 0 then suffix = candidate~substr(dot + 1)
          else suffix = candidate
          if suffix~caselessEquals(resolvedName) then do
            if found \= "" then do
              out["error"] = self~sqlUnsupported("ORDER BY column is ambiguous: " || resolvedName)
              return out
            end
            found = candidate
          end
        end
        if found = "" then do
          out["error"] = self~sqlUnsupported("ORDER BY currently requires a projected column: " || resolvedName)
          return out
        end
        resolvedName = found
      end
    end

    spec = .table~new
    spec["column"] = resolvedName
    spec["direction"] = direction
    spec["nullOrdering"] = nullOrdering
    specs~append(spec)
  end
  out["specs"] = specs
  return out

::method compareOrderRows private
  use arg leftRow, rightRow, specs
  -- Compatibility: callers such as FETCH WITH TIES may still pass the textual
  -- ORDER BY clause. Compile it once for this comparison boundary.
  if \specs~isA(.array) then do
    rows = .array~new
    rows~append(leftRow)
    rows~append(rightRow)
    compiled = self~compileOrderSpecs(specs, rows)
    if compiled["error"] \== .nil then return 0
    specs = compiled["specs"]
  end
  return self~compareCompiledOrderRows(leftRow, rightRow, specs)

::method compareCompiledOrderRows private
  use arg leftRow, rightRow, specs
  do spec over specs
    column = spec["column"]
    direction = spec["direction"]
    nullOrdering = spec["nullOrdering"]

    lv = leftRow[column]
    rv = rightRow[column]
    cmp = 0
    explicitNullComparison = .false

    if lv == .nil then do
      if rv \== .nil then do
        if nullOrdering = "LAST" then cmp = 1
        else cmp = -1
        explicitNullComparison = nullOrdering \= ""
      end
    end
    else if rv == .nil then do
      if nullOrdering = "LAST" then cmp = -1
      else cmp = 1
      explicitNullComparison = nullOrdering \= ""
    end
    else do
      if .NoSQLUnicodeSupport~isUnicodeValue(lv) then cmp = .NoSQLUnicodeSupport~compareValues(lv, rv)
      else if .NoSQLUnicodeSupport~isUnicodeValue(rv) then cmp = .NoSQLUnicodeSupport~compareValues(lv, rv)
      else do
      ls = lv~string
      rs = rv~string
      if datatype(ls, "N") & datatype(rs, "N") then do
        if ls < rs then cmp = -1
        else if ls > rs then cmp = 1
        if cmp = 0 then do; if ls \== rs then self~unsureOrder = .true; end; else if (cmp < 0) \= (ls << rs) then self~unsureOrder = .true
      end
      else do
        if self~unsure(ls, rs) then self~unsureOrder = .true
        if ls << rs then cmp = -1
        else if ls >> rs then cmp = 1
      end
      end
    end

    if direction = "DESC" & \explicitNullComparison then cmp = 0 - cmp
    if cmp \= 0 then return cmp
  end
  return 0

::method mergeSortRows private
  use arg rows, specs
  if rows~items < 2 then return rows
  width = 1
  source = rows
  do while width < source~items
    target = .array~new
    startAt = 1
    do while startAt <= source~items
      left = startAt
      leftEnd = left + width - 1
      if leftEnd > source~items then leftEnd = source~items
      right = leftEnd + 1
      rightEnd = right + width - 1
      if rightEnd > source~items then rightEnd = source~items
      li = left
      ri = right
      do while li <= leftEnd | ri <= rightEnd
        if li > leftEnd then do
          target~append(source[ri])
          ri += 1
        end
        else if ri > rightEnd then do
          target~append(source[li])
          li += 1
        end
        else if self~compareCompiledOrderRows(source[li], source[ri], specs) <= 0 then do
          target~append(source[li])
          li += 1
        end
        else do
          target~append(source[ri])
          ri += 1
        end
      end
      startAt += width * 2
    end
    source = target
    width *= 2
  end
  return source

::method boundedTopRows private
  use arg rows, specs, bound
  if bound <= 0 then return .array~new
  heap = .array~new
  sequence = 0

  do row over rows
    sequence += 1
    entry = .table~new
    entry["row"] = row
    entry["sequence"] = sequence

    if heap~items < bound then do
      heap~append(entry)
      self~heapSiftUpWorst(heap, heap~items, specs)
    end
    else if self~compareOrderEntries(entry, heap[1], specs) < 0 then do
      heap[1] = entry
      self~heapSiftDownWorst(heap, 1, specs)
    end
  end

  entries = self~mergeSortEntries(heap, specs)
  out = .array~new
  do entry over entries
    out~append(entry["row"])
  end
  return out

::method compareOrderEntries private
  use arg leftEntry, rightEntry, specs
  cmp = self~compareCompiledOrderRows(leftEntry["row"], rightEntry["row"], specs)
  if cmp \= 0 then return cmp
  if leftEntry["sequence"] < rightEntry["sequence"] then return -1
  if leftEntry["sequence"] > rightEntry["sequence"] then return 1
  return 0

::method heapSiftUpWorst private
  use arg heap, pos, specs
  do while pos > 1
    parent = trunc(pos / 2)
    if self~compareOrderEntries(heap[pos], heap[parent], specs) <= 0 then leave
    tmp = heap[parent]
    heap[parent] = heap[pos]
    heap[pos] = tmp
    pos = parent
  end

::method heapSiftDownWorst private
  use arg heap, pos, specs
  count = heap~items
  do forever
    left = pos * 2
    if left > count then leave
    right = left + 1
    worst = left
    if right <= count then do
      if self~compareOrderEntries(heap[right], heap[left], specs) > 0 then worst = right
    end
    if self~compareOrderEntries(heap[worst], heap[pos], specs) <= 0 then leave
    tmp = heap[pos]
    heap[pos] = heap[worst]
    heap[worst] = tmp
    pos = worst
  end

::method mergeSortEntries private
  use arg entries, specs
  if entries~items < 2 then return entries
  width = 1
  source = entries
  do while width < source~items
    target = .array~new
    startAt = 1
    do while startAt <= source~items
      left = startAt
      leftEnd = left + width - 1
      if leftEnd > source~items then leftEnd = source~items
      right = leftEnd + 1
      rightEnd = right + width - 1
      if rightEnd > source~items then rightEnd = source~items
      li = left
      ri = right
      do while li <= leftEnd | ri <= rightEnd
        if li > leftEnd then do
          target~append(source[ri]); ri += 1
        end
        else if ri > rightEnd then do
          target~append(source[li]); li += 1
        end
        else if self~compareOrderEntries(source[li], source[ri], specs) <= 0 then do
          target~append(source[li]); li += 1
        end
        else do
          target~append(source[ri]); ri += 1
        end
      end
      startAt += width * 2
    end
    source = target
    width *= 2
  end
  return source

::method parseTableRef private
  use arg text
  words = text~space~makeArray(" ")
  if words~items = 1 then do
    out = .table~new
    out["table"] = words[1]
    out["alias"] = words[1]
    return out
  end
  if words~items = 2 then do
    out = .table~new
    out["table"] = words[1]
    out["alias"] = words[2]
    return out
  end
  if words~items = 3 then do
    if words[2]~translate \= "AS" then return .nil
    out = .table~new
    out["table"] = words[1]
    out["alias"] = words[3]
    return out
  end
  return .nil

::method normalizeSinglePredicate private
  use arg predicate, relation
  if predicate~isA(.SQLComparisonPredicate) then do
    resolved = relation~resolve(predicate~column)
    if resolved == .nil then return .false
    predicate~column = resolved["sourceColumn"]
    return .true
  end
  if predicate~isA(.SQLNullPredicate) then do
    resolved = relation~resolve(predicate~column)
    if resolved == .nil then return .false
    predicate~column = resolved["sourceColumn"]
    return .true
  end
  if predicate~isA(.SQLExpressionComparisonPredicate) then do
    if \self~normalizeValueExpression(predicate~leftExpression, relation) then return .false
    return self~normalizeValueExpression(predicate~rightExpression, relation)
  end
  if predicate~isA(.SQLLikePredicate) then do
    if \self~normalizeValueExpression(predicate~valueExpression, relation) then return .false
    return self~normalizeValueExpression(predicate~patternExpression, relation)
  end
  if predicate~isA(.SQLBetweenPredicate) then do
    if \self~normalizeValueExpression(predicate~valueExpression, relation) then return .false
    if \self~normalizeValueExpression(predicate~lowExpression, relation) then return .false
    return self~normalizeValueExpression(predicate~highExpression, relation)
  end
  if predicate~isA(.SQLInPredicate) then do
    if \self~normalizeValueExpression(predicate~leftExpression, relation) then return .false
    do item over predicate~items
      if \self~normalizeValueExpression(item, relation) then return .false
    end
    return .true
  end
  if predicate~isA(.SQLColumnComparisonPredicate) then do
    leftResolved = relation~resolve(predicate~leftReference)
    if leftResolved == .nil then return .false
    rightResolved = relation~resolve(predicate~rightReference)
    if rightResolved == .nil then return .false
    predicate~leftReference = leftResolved["sourceColumn"]
    predicate~rightReference = rightResolved["sourceColumn"]
    return .true
  end
  if predicate~isA(.SQLLogicalPredicate) then do
    if \self~normalizeSinglePredicate(predicate~left, relation) then return .false
    return self~normalizeSinglePredicate(predicate~right, relation)
  end
  if predicate~isA(.SQLNotPredicate) then return self~normalizeSinglePredicate(predicate~child, relation)
  return .false

::method normalizeValueExpression private
  use arg expression, relation
  if expression~isA(.SQLLiteralValueExpression) then return .true
  if expression~isA(.SQLColumnValueExpression) then do
    resolved = relation~resolve(expression~reference)
    if resolved == .nil then return .false
    expression~reference = resolved["sourceColumn"]
    return .true
  end
  if expression~isA(.SQLFunctionValueExpression) then do
    do child over expression~arguments
      if \self~normalizeValueExpression(child, relation) then return .false
    end
    return .true
  end
  if expression~isA(.SQLCastValueExpression) then return self~normalizeValueExpression(expression~child, relation)
  if expression~isA(.SQLConcatValueExpression) then do
    if \self~normalizeValueExpression(expression~left, relation) then return .false
    return self~normalizeValueExpression(expression~right, relation)
  end
  return .false

::method simpleJoinPrefilter private
  use arg predicate, relation
  if \predicate~isA(.SQLComparisonPredicate) then return .nil
  if predicate~operator \= "=" then return .nil
  resolved = relation~resolve(predicate~column)
  if resolved == .nil then return .nil
  sidePredicate = .SQLComparisonPredicate~new(resolved["sourceColumn"], predicate~operator, predicate~value)
  out = .table~new
  out["side"] = resolved["side"]
  out["predicate"] = sidePredicate
  return out

::method projectionHasTopLevelAggregate private
  use arg projection
  do itemText over self~splitList(projection)
    parsed = self~parseProjectionSpec(itemText)
    if parsed == .nil then iterate
    expression = parsed["expression"]~strip
    upper = expression~translate
    if upper~startsWith("(SELECT ") then iterate
    do fn over "COUNT SUM AVG MIN MAX"~makeArray(" ")
      if upper~startsWith(fn || "(") then return .true
    end
    if upper~startsWith("COALESCE(") then do
      open = expression~pos("(")
      if open > 0 then do
        if self~matchingParen(expression, open) = expression~length then do
          args = self~splitList(expression~substr(open + 1, expression~length - open - 1))
          if args~items >= 2 then do
            firstArg = args[1]~strip~translate
            do fn over "COUNT SUM AVG MIN MAX"~makeArray(" ")
              if firstArg~startsWith(fn || "(") then return .true
            end
          end
        end
      end
    end
  end
  return .false

::method executeDerivedSelect private
  use arg projection, rest, orderBy = "", distinct = .false
  text = rest~strip
  closePos = self~matchingParen(text, 1)
  if closePos = 0 then return .nil
  tail = text~substr(closePos + 1)~strip
  whereText = ""
  wherePos = tail~translate~pos(" WHERE ")
  if wherePos > 0 then do
    whereText = tail~substr(wherePos + 7)~strip
    aliasText = tail~left(wherePos - 1)~strip
  end
  else aliasText = tail
  sourceText = text~left(closePos) || " " || aliasText
  source = self~buildDerivedAggregateSource(sourceText)
  if source == .nil then return .nil
  relation = source["relation"]
  rows = source["rows"]
  if whereText \= "" then do
    expressionComparison = self~splitTopLevelComparison(whereText)
    usedExpressionComparison = .false
    if expressionComparison \== .nil then do
      -- Derived relations may legitimately filter on arithmetic over projected
      -- window values, e.g. rn = (n + 1) / 2.  Evaluate both operands through
      -- the established scalar-expression engine before falling back to the
      -- token predicate parser.
      canEvaluate = .true
      if rows~items > 0 then do
        leftProbe = self~evaluateProjectionExpression(expressionComparison["left"], rows[1], relation)
        rightProbe = self~evaluateProjectionExpression(expressionComparison["right"], rows[1], relation)
        if \leftProbe["ok"] | \rightProbe["ok"] then canEvaluate = .false
      end
      if canEvaluate then do
        filtered = .array~new
        do row over rows
          leftValue = self~evaluateProjectionExpression(expressionComparison["left"], row, relation)
          rightValue = self~evaluateProjectionExpression(expressionComparison["right"], row, relation)
          if \leftValue["ok"] | \rightValue["ok"] then do
            canEvaluate = .false
            leave
          end
          lv = leftValue["value"]; rv = rightValue["value"]
          match = .false
          if lv \== .nil & rv \== .nil then do
            cmp = self~compareScalarValues(lv, rv)
            select
              when expressionComparison["operator"] = "=" then match = cmp = 0
              when expressionComparison["operator"] = "<>" | expressionComparison["operator"] = "!=" then match = cmp \= 0
              when expressionComparison["operator"] = ">" then match = cmp > 0
              when expressionComparison["operator"] = ">=" then match = cmp >= 0
              when expressionComparison["operator"] = "<" then match = cmp < 0
              when expressionComparison["operator"] = "<=" then match = cmp <= 0
              otherwise canEvaluate = .false
            end
          end
          if \canEvaluate then leave
          if match then filtered~append(row)
        end
        if canEvaluate then do
          rows = filtered
          usedExpressionComparison = .true
        end
      end
    end

    if \usedExpressionComparison then do
      predicate = .SQLPredicateParser~new~parse(whereText)
      if predicate == .nil then return self~sqlParseFailure("Invalid derived WHERE predicate")
      if \self~normalizeSinglePredicate(predicate, relation) then return self~sqlParseFailure("Unknown or ambiguous derived WHERE column")
      filtered = .array~new
      do row over rows
        if predicate~evaluate(row, relation) == .true then filtered~append(row)
      end
      rows = filtered
    end
  end
  resultSet = .DatabaseResult~new(.DatabaseOperationType~SELECT)
  resultSet~rows = rows
  resultSet~affectedRows = rows~items
  resultSet~rowsScanned = source["rowsScanned"]
  resultSet~accessPath = "DERIVED_" || source["accessPath"]
  if orderBy \= "" then do
    ordered = self~applyExpressionOrderBy(resultSet, orderBy, relation)
    if ordered~status \= .Error~SUCCESS then return ordered
    resultSet = ordered
  end
  resultSet = self~applyProjection(resultSet, projection, relation)
  if resultSet~status \= .Error~SUCCESS then return resultSet
  if distinct then resultSet = self~applyDistinct(resultSet)
  return resultSet

::method makeOlapGroupDescriptor private
  use arg item, relation
  groupItem = item~strip
  resolved = relation~resolve(groupItem)
  if resolved == .nil then return .nil
  grp = .table~new
  grp["kind"] = "COLUMN"
  grp["resolved"] = resolved
  grp["expression"] = groupItem
  return grp

::method parseOlapGroupingSets private
  use arg groupText, relation
  text = groupText~strip
  upper = text~translate
  sets = .array~new

  if upper~startsWith("GROUPING SETS") then do
    tail = text~substr(14)~strip
    if tail~left(1) \= "(" then return .nil
    close = self~matchingParen(tail, 1)
    if close \= tail~length then return .nil
    body = tail~substr(2, close - 2)
    do member over self~splitList(body)
      member = member~strip
      if member~left(1) \= "(" then return .nil
      mclose = self~matchingParen(member, 1)
      if mclose \= member~length then return .nil
      inside = member~substr(2, mclose - 2)~strip
      one = .array~new
      if inside \= "" then do
        do item over self~splitList(inside)
          grp = self~makeOlapGroupDescriptor(item, relation)
          if grp == .nil then return .nil
          one~append(grp)
        end
      end
      sets~append(one)
    end
    return sets
  end

  if upper~startsWith("ROLLUP") | upper~startsWith("CUBE") then do
    isCube = upper~startsWith("CUBE")
    if isCube then tail = text~substr(5)~strip
    else tail = text~substr(7)~strip
    if tail~left(1) \= "(" then return .nil
    close = self~matchingParen(tail, 1)
    if close \= tail~length then return .nil
    inside = tail~substr(2, close - 2)~strip
    dimensions = .array~new
    if inside \= "" then do
      do item over self~splitList(inside)
        grp = self~makeOlapGroupDescriptor(item, relation)
        if grp == .nil then return .nil
        dimensions~append(grp)
      end
    end

    if isCube then do
      count = dimensions~items
      combinations = 2 ** count
      do mask = combinations - 1 to 0 by -1
        one = .array~new
        do i = 1 to count
          bit = 2 ** (count - i)
          if mask // (bit * 2) >= bit then one~append(dimensions[i])
        end
        sets~append(one)
      end
    end
    else do
      do keep = dimensions~items to 0 by -1
        one = .array~new
        do i = 1 to keep
          one~append(dimensions[i])
        end
        sets~append(one)
      end
    end
    return sets
  end

  return .nil

::method olapSetContains private
  use arg groupingSet, spec
  do grp over groupingSet
    if spec["kind"] = "COLUMN" then do
      if grp["resolved"]["physicalName"]~caselessEquals(spec["resolved"]["physicalName"]) then return .true
    end
    else if grp["expression"]~space~caselessEquals(spec["expression"]~space) then return .true
  end
  return .false

::method executeOlapGroupingSelect private
  use arg specs, groupingSets, filteredRows, relation, havingText, orderBy, scanned, sourceAccessPath, distinct = .false

  -- Validate that every non-aggregate projection is one of the OLAP dimensions.
  do spec over specs
    if spec["kind"] = "COLUMN" | spec["kind"] = "EXPRESSION" then do
      known = .false
      do groupingSet over groupingSets
        if self~olapSetContains(groupingSet, spec) then do
          known = .true
          leave
        end
      end
      if \known then return self~sqlParseFailure("Projected expression is not in GROUPING SETS/ROLLUP/CUBE: " || spec["expression"])
    end
  end

  outRows = .array~new

  do groupingSet over groupingSets
    groups = .table~new
    groupOrder = .array~new

    if groupingSet~items = 0 then do
      groups["__ALL__"] = filteredRows
      groupOrder~append("__ALL__")
    end
    else do
      do row over filteredRows
        key = self~aggregateGroupKey(row, groupingSet)
        bucket = groups[key]
        if bucket == .nil then do
          bucket = .array~new
          groups[key] = bucket
          groupOrder~append(key)
        end
        bucket~append(row)
      end
    end

    do key over groupOrder
      bucket = groups[key]
      if havingText \= "" then do
        havingOk = self~havingHolds(havingText, bucket, relation, .nil)
        if havingOk == .nil then return self~sqlUnsupported("HAVING expression is outside the supported OLAP aggregate surface")
        if \havingOk then iterate
      end

      values = .table~new
      do spec over specs
        outputName = spec["alias"]
        if outputName = "" then outputName = spec["display"]

        if spec["kind"] = "COLUMN" then do
          if \self~olapSetContains(groupingSet, spec) then values[outputName] = .nil
          else if bucket~items = 0 then values[outputName] = .nil
          else values[outputName] = bucket[1][spec["resolved"]["physicalName"]]
        end
        else if spec["kind"] = "EXPRESSION" then do
          if \self~olapSetContains(groupingSet, spec) then values[outputName] = .nil
          else if bucket~items = 0 then values[outputName] = .nil
          else do
            evaluated = self~evaluateProjectionExpression(spec["expression"], bucket[1], spec["relation"])
            if \evaluated["ok"] then return self~sqlUnsupported("Grouped projection expression is not implemented: " || spec["expression"])
            values[outputName] = evaluated["value"]
          end
        end
        else if spec["kind"] = "LITERAL" then values[outputName] = spec["value"]
        else if spec["kind"] = "AGG_EXPRESSION" then do
          evaluated = self~evaluateAggregateExpression(spec["expression"], bucket, spec["relation"], .false, .nil)
          if evaluated == .nil | \evaluated["ok"] then return self~sqlUnsupported("Aggregate expression is not implemented: " || spec["expression"])
          values[outputName] = evaluated["value"]
        end
        else do
          aggregateOutput = self~aggregateValue(spec, bucket)
          if aggregateOutput == .nil then do
            if spec["coalesce"] == .true then aggregateOutput = spec["coalesceFallback"]
          end
          values[outputName] = aggregateOutput
        end
      end
      outRows~append(.DatabaseRow~new(values))
    end
  end

  rs = .DatabaseResult~new(.DatabaseOperationType~SELECT)
  rs~rows = outRows
  rs~affectedRows = outRows~items
  rs~rowsScanned = scanned
  rs~accessPath = "OLAP_GROUPING_" || sourceAccessPath
  if distinct then rs = self~applyDistinct(rs)
  return self~applyOrderBy(rs, orderBy)

::method executeAggregateSelect private
  use arg projection, rest, distinct = .false
  hasAggregate = self~projectionHasTopLevelAggregate(projection)
  restUpper = rest~translate
  groupPos = self~findTopLevelKeyword(rest, " GROUP BY ")
  if \hasAggregate then do
    if groupPos = 0 then return .nil
    -- SQL permits grouped queries whose projection contains grouped columns
    -- or literals without an aggregate.  This is especially useful inside
    -- EXISTS where only row existence matters.
  end

  orderBy = ""
  orderPos = self~findTopLevelKeyword(rest, " ORDER BY ")
  if orderPos > 0 then do
    orderBy = rest~substr(orderPos + 10)~strip
    rest = rest~left(orderPos - 1)~strip
  end

  havingText = ""
  havingPos = self~findTopLevelKeyword(rest, " HAVING ")
  if havingPos > 0 then do
    havingText = rest~substr(havingPos + 8)~strip
    rest = rest~left(havingPos - 1)~strip
  end

  groupText = ""
  groupPos = self~findTopLevelKeyword(rest, " GROUP BY ")
  if groupPos > 0 then do
    groupText = rest~substr(groupPos + 10)~strip
    rest = rest~left(groupPos - 1)~strip
  end

  whereText = ""
  wherePos = self~findTopLevelKeyword(rest, " WHERE ")
  if wherePos > 0 then do
    whereText = rest~substr(wherePos + 7)~strip
    rest = rest~left(wherePos - 1)~strip
  end

  source = self~buildAggregateSource(rest)
  if source == .nil then return self~sqlUnsupported("Aggregate FROM source is not implemented")
  relation = source["relation"]
  baseRows = source["rows"]
  scanned = source["rowsScanned"]

  specs = self~parseAggregateProjection(projection, relation)
  if specs == .nil then return self~sqlUnsupported("Aggregate projection is outside the supported aggregate surface")

  groupColumns = .array~new
  if groupText \= "" then do
    do item over self~splitList(groupText)
      groupItem = item~strip
      resolved = relation~resolve(groupItem)
      grp = .table~new
      if resolved \== .nil then do
        grp["kind"] = "COLUMN"
        grp["resolved"] = resolved
        grp["expression"] = groupItem
      end
      else do
        -- GROUP BY expressions use the same scalar evaluator as projection.
        -- Syntax is validated against an actual source row below where possible.
        grp["kind"] = "EXPRESSION"
        grp["resolved"] = .nil
        grp["expression"] = groupItem
        grp["relation"] = relation
      end
      groupColumns~append(grp)
    end
  end

  isOlapGrouping = .false
  groupUpper = groupText~strip~translate
  if groupUpper~startsWith("GROUPING SETS") | groupUpper~startsWith("ROLLUP") | groupUpper~startsWith("CUBE") then isOlapGrouping = .true

  if \isOlapGrouping then do
    do spec over specs
      if spec["kind"] = "COLUMN" | spec["kind"] = "EXPRESSION" then do
        if groupColumns~items = 0 then return self~sqlParseFailure("Non-aggregate projection requires GROUP BY")
        matched = .false
        do grp over groupColumns
          if spec["kind"] = "COLUMN" & grp["kind"] = "COLUMN" then do
            if grp["resolved"]["physicalName"]~caselessEquals(spec["resolved"]["physicalName"]) then matched = .true
          end
          else if grp["expression"]~space~caselessEquals(spec["expression"]~space) then matched = .true
        end
        if \matched & spec["kind"] = "EXPRESSION" then matched = self~expressionUsesOnlyGroupColumns(spec["expression"], groupColumns, relation)
        if \matched then return self~sqlParseFailure("Projected expression is not in GROUP BY: " || spec["expression"])
      end
    end
  end

  filteredRows = baseRows
  if whereText \= "" then do
    filteredRows = .array~new
    /* dev8: IN (SELECT ...) expands first, as in plain SELECT */
    expandedWhere = self~expandSetSubqueryPredicates(whereText)
    if expandedWhere["error"] == .nil & self~findScalarSubqueryOpen(expandedWhere["text"]) = 0 then do
      predicate = .SQLPredicateParser~new~parse(expandedWhere["text"])
      if predicate == .nil then return self~sqlParseFailure("Invalid aggregate WHERE predicate")
      do row over baseRows
        if predicate~evaluate(row, relation) == .true then filteredRows~append(row)
      end
    end
    else if self~findScalarSubqueryOpen(whereText) > 0 then do
      do row over baseRows
        expanded = self~bindScalarSubqueries(whereText, row, relation)
        if expanded == .nil then return self~sqlUnsupported("Correlated scalar subquery in WHERE could not be evaluated")
        predicate = .SQLPredicateParser~new~parse(expanded)
        if predicate == .nil then return self~sqlParseFailure("Invalid aggregate WHERE predicate")
        if predicate~evaluate(row, relation) == .true then filteredRows~append(row)
      end
    end
    else do
      predicate = .SQLPredicateParser~new~parse(whereText)
      if predicate == .nil then return self~sqlParseFailure("Invalid aggregate WHERE predicate")
      do row over baseRows
        if predicate~evaluate(row, relation) == .true then filteredRows~append(row)
      end
    end
  end

  olapGroupingSets = .nil
  groupUpper = groupText~strip~translate
  if groupUpper~startsWith("GROUPING SETS") | groupUpper~startsWith("ROLLUP") | groupUpper~startsWith("CUBE") then do
    olapGroupingSets = self~parseOlapGroupingSets(groupText, relation)
    if olapGroupingSets == .nil then return self~sqlParseFailure("Invalid GROUPING SETS/ROLLUP/CUBE clause")
    return self~executeOlapGroupingSelect(specs, olapGroupingSets, filteredRows, relation, havingText, orderBy, scanned, source["accessPath"], distinct)
  end

  groups = .table~new
  order = .array~new
  if groupColumns~items = 0 then do
    groups["__ALL__"] = filteredRows
    order~append("__ALL__")
  end
  else do
    do row over filteredRows
      key = self~aggregateGroupKey(row, groupColumns)
      bucket = groups[key]
      if bucket == .nil then do
        bucket = .array~new
        groups[key] = bucket
        order~append(key)
      end
      bucket~append(row)
    end
  end

  outRows = .array~new
  if groupColumns~items = 0 then do
    if groups["__ALL__"] == .nil then groups["__ALL__"] = .array~new
  end
  do key over order
    bucket = groups[key]
    if havingText \= "" then do
      havingOk = self~havingHolds(havingText, bucket, relation, groupColumns)
      if havingOk == .nil then return self~sqlUnsupported("HAVING expression is outside the supported aggregate surface")
      if \havingOk then iterate
    end
    values = .table~new
    do spec over specs
      outputName = spec["alias"]
      if outputName = "" then outputName = spec["display"]
      if spec["kind"] = "COLUMN" then do
        if bucket~items = 0 then values[outputName] = .nil
        else values[outputName] = bucket[1][spec["resolved"]["physicalName"]]
      end
      else if spec["kind"] = "EXPRESSION" then do
        if bucket~items = 0 then values[outputName] = .nil
        else do
          evaluated = self~evaluateProjectionExpression(spec["expression"], bucket[1], spec["relation"])
          if \evaluated["ok"] then return self~sqlUnsupported("Grouped projection expression is not implemented: " || spec["expression"])
          values[outputName] = evaluated["value"]
        end
      end
      else if spec["kind"] = "LITERAL" then values[outputName] = spec["value"]
      else if spec["kind"] = "AGG_EXPRESSION" then do
        evaluated = self~evaluateAggregateExpression(spec["expression"], bucket, spec["relation"], .false, groupColumns)
        if evaluated == .nil | \evaluated["ok"] then return self~sqlUnsupported("Aggregate expression is not implemented: " || spec["expression"])
        values[outputName] = evaluated["value"]
      end
      else do
        aggregateOutput = self~aggregateValue(spec, bucket)
        if aggregateOutput == .nil then do
          if spec["coalesce"] == .true then aggregateOutput = spec["coalesceFallback"]
        end
        values[outputName] = aggregateOutput
      end
    end
    outRows~append(.DatabaseRow~new(values))
  end

  rs = .DatabaseResult~new(.DatabaseOperationType~SELECT)
  rs~rows = outRows
  rs~affectedRows = outRows~items
  rs~rowsScanned = scanned
  rs~accessPath = "AGGREGATE_" || source["accessPath"]
  if distinct then rs = self~applyDistinct(rs)
  return self~applyOrderBy(rs, orderBy)

::method buildAggregateSource private
  use arg sourceText
  text = sourceText~strip
  if text~left(1) = "(" then return self~buildDerivedAggregateSource(text)
  upper = " " || self~maskQuoted(text)~translate || " "
  if upper~pos(" LEFT JOIN ") > 0 then return self~buildLeftJoinAggregateSource(text)
  if upper~pos(" JOIN ") > 0 then return self~buildInnerJoinAggregateSource(text)
  ref = self~parseTableRef(text)
  if ref == .nil then return .nil
  obj = self~engine~table(ref["table"])
  if obj == .nil then return .nil
  relation = .SQLRelationDefinition~new(obj~definition, ref["alias"])
  rows = obj~readRows
  out = .table~new
  out["relation"] = relation
  out["rows"] = rows
  out["rowsScanned"] = rows~items
  out["accessPath"] = "TABLE_SCAN"
  return out

::method buildLeftJoinAggregateSource private
  use arg joinText
  firstPos = joinText~translate~pos(" LEFT JOIN ")
  if firstPos = 0 then return .nil
  baseRef = self~parseTableRef(joinText~left(firstPos - 1)~strip)
  if baseRef == .nil then return .nil
  baseObj = self~engine~table(baseRef["table"])
  if baseObj == .nil then return .nil
  entries = .array~new
  baseEntry = .table~new
  baseEntry["table"] = baseObj; baseEntry["definition"] = baseObj~definition; baseEntry["alias"] = baseRef["alias"]
  entries~append(baseEntry)
  joinSpecs = .array~new
  cursor = firstPos
  do while cursor > 0
    segmentStart = cursor + 11
    remaining = joinText~substr(segmentStart)~strip
    nextRel = remaining~translate~pos(" LEFT JOIN ")
    if nextRel > 0 then segment = remaining~left(nextRel - 1)~strip
    else segment = remaining
    onPos = segment~translate~pos(" ON ")
    if onPos = 0 then return .nil
    rightRef = self~parseTableRef(segment~left(onPos - 1)~strip)
    if rightRef == .nil then return .nil
    rightObj = self~engine~table(rightRef["table"])
    if rightObj == .nil then return .nil
    spec = .table~new
    spec["onText"] = segment~substr(onPos + 4)~strip
    spec["entry"] = .table~new
    spec["entry"]["table"] = rightObj; spec["entry"]["definition"] = rightObj~definition; spec["entry"]["alias"] = rightRef["alias"]
    entries~append(spec["entry"]); joinSpecs~append(spec)
    if nextRel = 0 then leave
    cursor = segmentStart - 1 + nextRel
  end
  relation = .SQLAliasRelationDefinition~new(entries)
  rows = .array~new
  baseRows = baseObj~readRows
  do rawRow over baseRows; rows~append(self~qualifiedAliasRow(baseEntry, rawRow)); end
  scanned = baseRows~items
  joinedAliases = .table~new; joinedAliases[baseEntry["alias"]~translate] = .true
  do spec over joinSpecs
    entry = spec["entry"]
    onPredicate = .SQLPredicateParser~new~parse(spec["onText"])
    connector = self~findAliasJoinConnector(onPredicate, relation, entry["alias"], joinedAliases)
    if connector == .nil then return .nil
    rightRows = entry["table"]~readRows; scanned += rightRows~items
    rows = self~extendByLeftPredicateJoin(rows, entry, rightRows, connector, onPredicate, relation)
    joinedAliases[entry["alias"]~translate] = .true
  end
  out = .table~new
  out["relation"] = relation; out["rows"] = rows; out["rowsScanned"] = scanned; out["accessPath"] = "LEFT_HASH_CHAIN"
  return out

::method buildInnerJoinAggregateSource private
  use arg joinText
  firstPos = joinText~translate~pos(" JOIN ")
  if firstPos = 0 then return .nil
  baseRef = self~parseTableRef(joinText~left(firstPos - 1)~strip)
  if baseRef == .nil then return .nil
  baseObj = self~engine~table(baseRef["table"])
  if baseObj == .nil then return .nil
  entries = .array~new
  baseEntry = .table~new
  baseEntry["table"] = baseObj
  baseEntry["definition"] = baseObj~definition
  baseEntry["alias"] = baseRef["alias"]
  entries~append(baseEntry)
  joinSpecs = .array~new
  cursor = firstPos
  do while cursor > 0
    segmentStart = cursor + 6
    remaining = joinText~substr(segmentStart)~strip
    nextRel = remaining~translate~pos(" JOIN ")
    if nextRel > 0 then segment = remaining~left(nextRel - 1)~strip
    else segment = remaining
    onPos = segment~translate~pos(" ON ")
    if onPos = 0 then return .nil
    rightRef = self~parseTableRef(segment~left(onPos - 1)~strip)
    if rightRef == .nil then return .nil
    rightObj = self~engine~table(rightRef["table"])
    if rightObj == .nil then return .nil
    spec = .table~new
    spec["onText"] = segment~substr(onPos + 4)~strip
    spec["entry"] = .table~new
    spec["entry"]["table"] = rightObj
    spec["entry"]["definition"] = rightObj~definition
    spec["entry"]["alias"] = rightRef["alias"]
    entries~append(spec["entry"])
    joinSpecs~append(spec)
    if nextRel = 0 then leave
    cursor = segmentStart - 1 + nextRel
  end
  relation = .SQLAliasRelationDefinition~new(entries)
  rows = .array~new
  baseRows = baseObj~readRows
  do rawRow over baseRows
    rows~append(self~qualifiedAliasRow(baseEntry, rawRow))
  end
  scanned = baseRows~items
  joinedAliases = .table~new
  joinedAliases[baseEntry["alias"]~translate] = .true
  do spec over joinSpecs
    entry = spec["entry"]
    onPredicate = .SQLPredicateParser~new~parse(spec["onText"])
    connector = self~findAliasJoinConnector(onPredicate, relation, entry["alias"], joinedAliases)
    if connector == .nil then return .nil
    rightRows = entry["table"]~readRows
    scanned += rightRows~items
    rows = self~extendByInnerPredicateJoin(rows, entry, rightRows, connector, onPredicate, relation)
    joinedAliases[entry["alias"]~translate] = .true
  end
  out = .table~new
  out["relation"] = relation
  out["rows"] = rows
  out["rowsScanned"] = scanned
  out["accessPath"] = "INNER_HASH_CHAIN"
  return out

::method buildDerivedAggregateSource private
  use arg text
  closePos = self~matchingParen(text, 1)
  if closePos = 0 then return .nil
  inner = text~substr(2, closePos - 2)~strip
  alias = text~substr(closePos + 1)~strip
  if alias = "" then return .nil
  if alias~words > 1 then return .nil
  if self~hasTopLevelUnion(inner) then subRs = self~executeUnionSelect(inner)
  else subRs = self~executeSelect(inner)
  if subRs~status \= .Error~SUCCESS then return .nil
  names = .array~new
  sourceNames = .array~new

  -- Derived-table column names are the SELECT output names, not the internal
  -- qualified source keys.  `SELECT e.full_name` therefore exposes
  -- `full_name` to the outer query unless an explicit alias says otherwise.
  fromPos = self~findTopLevelKeyword(inner, " FROM ")
  if fromPos > 0 then do
    proj = inner~substr(8, fromPos - 8)~strip
    if proj \= "*" then do
      do item over self~splitList(proj)
        spec = self~parseProjectionSpec(item)
        if spec == .nil then return .nil
        sourceName = spec["alias"]
        if sourceName = "" then sourceName = spec["expression"]
        outputName = spec["alias"]
        if outputName = "" then do
          outputName = spec["expression"]~strip
          dot = outputName~lastPos(".")
          if dot > 0 & outputName~pos("(") = 0 & outputName~pos(" ") = 0 then outputName = outputName~substr(dot + 1)
        end
        sourceNames~append(sourceName)
        names~append(outputName)
      end
    end
  end

  if names~items = 0 then do
    if subRs~rows~items = 0 then return .nil
    do name over subRs~rows[1]~values~allIndexes
      names~append(name)
      sourceNames~append(name)
    end
  end

  relation = .SQLDerivedRelationDefinition~new(alias, names)
  rows = .array~new
  do raw over subRs~rows
    vals = .table~new
    do i = 1 to names~items
      vals[alias || "." || names[i]] = raw[sourceNames[i]]
    end
    rows~append(.DatabaseRow~new(vals))
  end
  out = .table~new
  out["relation"] = relation
  out["rows"] = rows
  out["rowsScanned"] = subRs~rowsScanned
  out["accessPath"] = "DERIVED"
  return out

/* dev21: HAVING.  A condition with a column of GROUP BY gave no row and no error, because the name was taken for a text: HAVING ID = 1,
   NOT ID = 1, ID = 1 OR ID = 2.  A comparison with aggregates goes the way it always went.  For all else the aggregates are worked out,
   and what stands then is a predicate over a row of the group.  A name that is no column of GROUP BY: .nil, which is refused. */
::method havingHolds private
  use arg text, bucket, relation, groupColumns
  masked = " " || self~maskQuoted(text)~translate~translate("  ", "()") || " "
  other = .false
  do word over "OR NOT IS BETWEEN IN LIKE"~makeArray(" "); if masked~pos(" " || word || " ") > 0 then other = .true; end
  if masked~pos(" SELECT ") > 0 then other = .false
  if \other then do
    holds = self~evaluateHavingPredicate(text, bucket, relation, groupColumns)
    if holds \== .nil then return holds
  end
  if masked~pos(" SELECT ") > 0 | masked~pos(" FILTER ") > 0 then return .nil
  worked = self~aggregatesWorkedOut(text, bucket, relation, .true)
  if worked == .nil then return .nil
  if \self~onlyGrouped(worked, groupColumns, relation) then return .nil
  predicate = .SQLPredicateParser~new~parse(worked)
  if predicate == .nil then return .nil
  if bucket~items > 0 then row = bucket[1]; else row = .DatabaseRow~new(.table~new)
  return predicate~evaluate(row, relation) == .true

/* dev21: is every name in this expression, outside of quotes, a column of GROUP BY, a function or a word of SQL? */
::method onlyGrouped private
  use arg text, groupColumns, relation
  masked = self~maskQuoted(text); letters = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789_$#@."; i = 1
  allowed = .table~new
  if groupColumns \== .nil then do grp over groupColumns; if grp["kind"] = "COLUMN" then allowed[grp["resolved"]["physicalName"]~translate] = .true; end
  do while i <= masked~length
    ch = masked~subChar(i)
    if letters~pos(ch) = 0 then do; i += 1; iterate; end
    e = masked~verify(letters, "N", i); if e = 0 then e = masked~length + 1
    name = text~substr(i, e - i); i = e
    if datatype(name, "N") | "0123456789."~pos(name~left(1)) > 0 then iterate
    if masked~substr(e)~strip("L")~left(1) = "(" then iterate
    resolved = relation~resolve(name)
    if resolved == .nil then do; if wordPos(name~translate, "AND OR NOT IS NULL BETWEEN IN LIKE ESCAPE TRUE FALSE CASE WHEN THEN ELSE END AS CURRENT DATE TIME TIMESTAMP") = 0 then return .false; iterate; end
    if allowed[resolved["physicalName"]~translate] == .nil then return .false
  end
  return .true

::method evaluateHavingPredicate private
  use arg text, bucket, relation, groupColumns = .nil
  andPos = self~findTopLevelKeyword(" " || text || " ", " AND ")
  if andPos > 0 then do
    padded = " " || text || " "
    leftText = padded~left(andPos - 1)~strip
    rightText = padded~substr(andPos + 5)~strip
    leftOk = self~evaluateHavingPredicate(leftText, bucket, relation, groupColumns)
    if leftOk == .nil then return .nil
    if \leftOk then return .false
    return self~evaluateHavingPredicate(rightText, bucket, relation, groupColumns)
  end
  parsed = self~splitTopLevelComparison(text)
  if parsed == .nil then return .nil
  left = self~evaluateAggregateOperand(parsed["left"], bucket, relation, groupColumns)
  if left == .nil then return .nil
  right = self~evaluateAggregateOperand(parsed["right"], bucket, relation, groupColumns)
  if right == .nil then return .nil
  lv = left["value"]
  rv = right["value"]
  if lv == .nil | rv == .nil then return .false
  op = parsed["operator"]
  if datatype(lv~string, "N") & datatype(rv~string, "N") then do
    select
      when op = ">" then return lv > rv
      when op = ">=" then return lv >= rv
      when op = "<" then return lv < rv
      when op = "<=" then return lv <= rv
      when op = "=" then return lv = rv
      when op = "<>" | op = "!=" then return lv \= rv
      otherwise return .nil
    end
  end
  select
    when op = "=" then return lv~string == rv~string
    when op = "<>" | op = "!=" then return lv~string \== rv~string
    otherwise return .nil
  end

::method evaluateAggregateOperand private
  use arg operand, bucket, relation, groupColumns = .nil
  text = operand~strip
  if text~left(1) = "(" then do
    close = self~matchingParen(text, 1)
    if close = text~length then do
      inner = text~substr(2, text~length - 2)~strip
      if inner~translate~startsWith("SELECT ") then do
        boundInner = inner
        if bucket~items > 0 then boundInner = self~bindOuterReferences(inner, bucket[1], relation)
        rs = self~executeSelect(boundInner)
        if rs~status \= .Error~SUCCESS then return .nil
        if rs~rows~items = 0 then value = .nil
        else do
          indexes = rs~rows[1]~values~allIndexes
          if indexes~items = 0 then value = .nil
          else value = rs~rows[1][indexes[1]]
        end
        out = .table~new; out["value"] = value; return out
      end
    end
  end
  -- HAVING operands are expressions, not projection specifications.  Add a
  -- synthetic alias so parseProjectionSpec cannot mistake the final token of
  -- FILTER (WHERE ...) for an implicit output alias.
  specs = self~parseAggregateProjection(text || " AS __having_operand", relation)
  if specs \== .nil then do
    if specs~items = 1 then do
      spec = specs[1]
      if spec["kind"] = "AGGREGATE" then do
        out = .table~new; out["value"] = self~aggregateValue(spec, bucket); return out
      end
    end
  end
  /* dev20: SUM(C) * 2 + 1.  It was taken for a text, and no row came and no error */
  if self~arithmeticSplit(text) > 0 then do
    computed = self~evaluateAggregateExpression(text, bucket, relation, .true, groupColumns)
    if computed == .nil then return .nil
    if \computed["ok"] then return .nil
    out = .table~new; out["value"] = computed["value"]; return out
  end
  /* dev21: a value is a number, NULL, TRUE, FALSE or stands in quotes.  A name is no value: havingHolds looks at it */
  first = text~left(1)
  if \(datatype(text, "N") | wordPos(text~translate, "NULL TRUE FALSE") > 0 | ((first = "'" | first = '"') & text~right(1) = first & text~length > 1)) then return .nil
  lit = self~literal(text)
  out = .table~new; out["value"] = lit; return out

/* dev21: a column beside an aggregate, SUM(C) + ID, was NULL, without a word.  It has the value that the whole group has; one that is not
   in GROUP BY is refused. */
::method evaluateAggregateExpression private
  use arg expression, bucket, relation, aggregatesOnly = .false, groupColumns = .nil
  text = self~aggregatesWorkedOut(expression, bucket, relation)
  if text == .nil then return .nil
  if \self~onlyGrouped(text, groupColumns, relation) then return .nil
  if bucket~items > 0 then row = bucket[1]; else row = .DatabaseRow~new(.table~new)
  return self~evaluateProjectionExpression(text, row, relation)

/* the expression with a value in the place of each aggregate, or .nil */
::method aggregatesWorkedOut private
  use arg expression, bucket, relation, predicate = .false      /* predicate: SUM(C) IS NULL is answered here, the parser wants a column before IS */
  text = expression~strip
  do forever
    upper = self~maskQuoted(text)~translate
    best = 0
    bestFn = ""
    do fn over "COUNT SUM AVG MIN MAX"~makeArray(" ")
      probe = fn || "("
      p = upper~pos(probe)
      if p > 0 then if best = 0 | p < best then do; best = p; bestFn = fn; end
    end
    if best = 0 then leave
    openPos = best + bestFn~length
    closePos = self~matchingParen(text, openPos)
    if closePos = 0 then return .nil
    callText = text~substr(best, closePos - best + 1)
    specs = self~parseAggregateProjection(callText, relation)
    if specs == .nil | specs~items \= 1 then return .nil
    spec = specs[1]
    if spec["kind"] \= "AGGREGATE" then return .nil
    value = self~aggregateValue(spec, bucket)
    literal = self~sqlLiteralForDynamicValue(value); rest = text~substr(closePos + 1)
    if predicate then if rest~strip("L")~translate~startsWith("IS ") then do
      parse upper value rest~space with . w1 w2 .; if w1 = "NOT" then n = w2; else n = w1
      if n~strip("T", ")") == "NULL" then do
        if (value == .nil) \== (w1 = "NOT") then literal = "1 = 1"; else literal = "1 = 0"
        rest = rest~substr(rest~translate~pos("NULL") + 4)
      end
    end
    text = text~left(best - 1) || literal || rest
  end
  return text

::method splitTopLevelComparison private
  use arg text
  ops = ">= <= <> != > < ="
  depth = 0
  quote = ""
  i = 1
  do while i <= text~length
    ch = text~substr(i,1)
    if quote \= "" then do
      if ch = quote then quote = ""
      i += 1; iterate
    end
    if ch = "'" | ch = '"' then do; quote = ch; i += 1; iterate; end
    if ch = "(" then do; depth += 1; i += 1; iterate; end
    if ch = ")" then do; depth -= 1; i += 1; iterate; end
    if depth = 0 then do
      do op over ops~makeArray(" ")
        if text~substr(i, op~length) = op then do
          out = .table~new
          out["left"] = text~left(i - 1)~strip
          out["operator"] = op
          out["right"] = text~substr(i + op~length)~strip
          return out
        end
      end
    end
    i += 1
  end
  return .nil

::method parseAggregateProjection private
  use arg projection, relation
  specs = .array~new
  do itemText over self~splitList(projection)
    parsed = self~parseProjectionSpec(itemText)
    if parsed == .nil then return .nil
    expression = parsed["expression"]~strip
    upper = expression~translate
    spec = .table~new
    spec["alias"] = parsed["alias"]
    spec["expression"] = expression
    spec["display"] = expression
    spec["filterPredicate"] = .nil

    -- SQL aggregate FILTER is part of the aggregate invocation semantics:
    --   COUNT(*) FILTER (WHERE predicate)
    -- Parse and normalize the predicate once, then let aggregateValue apply it
    -- row-by-row before COUNT/SUM/AVG/MIN/MAX sees the bucket.
    filterPos = self~findTopLevelKeyword(expression, " FILTER ")
    if filterPos > 0 then do
      filterBase = expression~left(filterPos - 1)~strip
      filterTail = expression~substr(filterPos + 8)~strip
      if filterTail~left(1) \= "(" then return .nil
      if self~matchingParen(filterTail, 1) \= filterTail~length then return .nil
      filterBody = filterTail~substr(2, filterTail~length - 2)~strip
      if \filterBody~translate~startsWith("WHERE ") then return .nil
      filterWhere = filterBody~substr(7)~strip
      if filterWhere = "" then return .nil
      filterPredicate = .SQLPredicateParser~new~parse(filterWhere)
      if filterPredicate == .nil then return .nil
      if \self~normalizeSinglePredicate(filterPredicate, relation) then return .nil
      spec["filterPredicate"] = filterPredicate
      expression = filterBase
      upper = expression~translate
    end

    if upper~startsWith("COALESCE(") then do
      outerOpen = expression~pos("(")
      if outerOpen = 0 then return .nil
      if self~matchingParen(expression, outerOpen) \= expression~length then return .nil
      coalesceArgs = self~splitList(expression~substr(outerOpen + 1, expression~length - outerOpen - 1))
      if coalesceArgs~items \= 2 then return .nil
      innerSpecs = self~parseAggregateProjection(coalesceArgs[1], relation)
      if innerSpecs == .nil then return .nil
      if innerSpecs~items \= 1 then return .nil
      innerSpec = innerSpecs[1]
      if innerSpec["kind"] \= "AGGREGATE" then return .nil
      fallbackText = coalesceArgs[2]~strip
      if relation~resolve(fallbackText) \== .nil then do      /* dev21: COALESCE(SUM(C), ID) gave the text ID */
        spec["kind"] = "AGG_EXPRESSION"; spec["relation"] = relation; specs~append(spec); iterate
      end
      fallbackValue = self~literal(fallbackText)
      if fallbackValue == .nil then do
        if fallbackText~translate \= "NULL" then return .nil
      end
      innerSpec["alias"] = parsed["alias"]
      innerSpec["expression"] = expression
      innerSpec["display"] = expression
      innerSpec["coalesce"] = .true
      innerSpec["coalesceFallback"] = fallbackValue
      specs~append(innerSpec)
      iterate
    end
    -- v0.31 aggregate arithmetic/function composition.
    aggArithmetic = self~findTopLevelArithmetic(expression, "/") > 0 | self~findTopLevelArithmetic(expression, "-") > 0 | ,
                    self~findTopLevelArithmetic(expression, "+") > 0 | self~findTopLevelArithmetic(expression, "*") > 0
    startsAggregate = .false
    do aggregateFn over "COUNT SUM AVG MIN MAX"~makeArray(" ")
      if upper~startsWith(aggregateFn || "(") then startsAggregate = .true
    end
    if startsAggregate & aggArithmetic | upper~startsWith("NULLIF(") then do
      spec["kind"] = "AGG_EXPRESSION"
      spec["relation"] = relation
      specs~append(spec)
      iterate
    end
    open = expression~pos("(")
    if open = 0 then do
      resolved = relation~resolve(expression)
      if resolved \== .nil then do
        spec["kind"] = "COLUMN"
        spec["resolved"] = resolved
        specs~append(spec)
        iterate
      end
      literalValue = self~literal(expression)
      literalUpper = expression~translate
      if literalValue \== .nil | literalUpper = "NULL" | literalUpper = "TRUE" | literalUpper = "FALSE" | datatype(expression, "N") then do
        spec["kind"] = "LITERAL"
        spec["value"] = literalValue
        specs~append(spec)
        iterate
      end
      if expression~length >= 2 then do
        if expression~left(1) = "'" & expression~right(1) = "'" then do
          spec["kind"] = "LITERAL"
          spec["value"] = literalValue
          specs~append(spec)
          iterate
        end
      end
      return .nil
    end
    if expression~right(1) \= ")" then return .nil
    fn = expression~left(open - 1)~strip~translate
    if wordpos(fn, "COUNT SUM AVG MIN MAX") = 0 then do
      if wordpos(fn, "UPPER LOWER SUBSTR") > 0 then do
        spec["kind"] = "EXPRESSION"
        spec["relation"] = relation
        specs~append(spec)
        iterate
      end
      return .nil
    end
    argText = expression~substr(open + 1, expression~length - open - 1)~strip
    spec["kind"] = "AGGREGATE"
    spec["function"] = fn
    if fn = "COUNT" then do
      spec["distinct"] = .false
      if argText~translate~startsWith("DISTINCT ") then do
        argText = argText~substr(10)~strip
        if argText = "" | argText = "*" then return .nil
        spec["distinct"] = .true
      end
      if argText = "*" then do
        spec["star"] = .true
        spec["resolved"] = .nil
      end
      else do
        resolved = relation~resolve(argText)
        if resolved == .nil then return .nil
        spec["star"] = .false
        spec["resolved"] = resolved
      end
    end
    else do
      if argText = "*" then return .nil
      resolved = relation~resolve(argText)
      if resolved == .nil then do
        -- v0.18: aggregate expressions are evaluated row-by-row.  This is
        -- deliberately expression-based rather than SQL-text interpolation.
        if fn \= "SUM" then do
          if fn \= "AVG" then return .nil
        end
        spec["resolved"] = .nil
        spec["expressionArg"] = argText
        spec["relation"] = relation
      end
      else do
        spec["resolved"] = resolved
        col = resolved["column"]
        if fn = "SUM" | fn = "AVG" then do
          if col~type \= "INTEGER" then do
            if col~type \= "DECIMAL" then do
              if col~type \= "UNKNOWN" then return .nil
            end
          end
        end
      end
      spec["star"] = .false
    end
    spec["relation"] = relation
    specs~append(spec)
  end
  return specs

::method expressionUsesOnlyGroupColumns private
  use arg expression, groupColumns, relation
  allowed = .table~new
  do grp over groupColumns
    if grp["kind"] = "COLUMN" then allowed[grp["resolved"]["physicalName"]~translate] = .true
  end
  text = expression
  do ch over "( ) , + - * / | = < >"~makeArray(" ")
    text = text~changeStr(ch, " ")
  end
  do token over text~space~makeArray(" ")
    candidate = token~strip
    if candidate = "" then iterate
    if candidate~left(1) = "'" | candidate~left(1) = '"' then iterate
    resolved = relation~resolve(candidate)
    if resolved == .nil then iterate
    if allowed[resolved["physicalName"]~translate] == .nil then return .false
  end
  return .true

::method aggregateGroupKey private
  use arg row, groupColumns
  key = ""
  first = .true
  do grp over groupColumns
    if grp["kind"] = "COLUMN" then value = row[grp["resolved"]["physicalName"]]
    else do
      evaluated = self~evaluateProjectionExpression(grp["expression"], row, grp["relation"])
      if \evaluated["ok"] then value = .nil
      else value = evaluated["value"]
    end
    if value == .nil then token = "N:"
    else token = "V:" || value~string~length || ":" || value~string
    if value \== .nil & grp["kind"] = "COLUMN" then if wordPos(grp["resolved"]["column"]~type, "INTEGER DECIMAL") > 0 then token = sqlGeneralKey(value, .SQLGeneralType~new(grp["resolved"]["column"]))      /* dev22 */
    if first then first = .false
    else key ||= "|"
    key ||= token
  end
  return key

::method aggregateValue private
  use arg spec, bucket
  fn = spec["function"]
  filterPredicate = spec["filterPredicate"]
  relation = spec["relation"]

  if fn = "COUNT" then do
    if spec["star"] then do
      if filterPredicate == .nil then return bucket~items
      count = 0
      do row over bucket
        if filterPredicate~evaluate(row, relation) == .true then count += 1
      end
      return count
    end
    count = 0
    resolved = spec["resolved"]
    distinct = spec["distinct"]
    if distinct == .nil then distinct = .false
    seen = .table~new
    do row over bucket
      if filterPredicate \== .nil then if filterPredicate~evaluate(row, relation) \== .true then iterate
      value = row[resolved["physicalName"]]
      if value == .nil then iterate
      if distinct then do
        token = value~string
        if wordPos(resolved["column"]~type, "INTEGER DECIMAL") > 0 then token = sqlGeneralKey(value, .SQLGeneralType~new(resolved["column"]))      /* dev22: 1 and 1.00 are one */
        if seen[token] \== .nil then iterate
        seen[token] = .true
      end
      count += 1
    end
    return count
  end

  resolved = spec["resolved"]
  expressionArg = spec["expressionArg"]
  relation = spec["relation"]
  have = .false
  total = 0
  count = 0
  minimum = .nil
  maximum = .nil
  if resolved == .nil then col = .nil
  else col = resolved["column"]
  do row over bucket
    if filterPredicate \== .nil then if filterPredicate~evaluate(row, relation) \== .true then iterate
    if resolved == .nil then do
      evaluated = self~evaluateProjectionExpression(expressionArg, row, relation)
      if \evaluated["ok"] then return .nil
      value = evaluated["value"]
      if value \== .nil then do
        if \datatype(value~string, "N") then return .nil
      end
    end
    else value = row[resolved["physicalName"]]
    if value == .nil then iterate
    count += 1
    if fn = "SUM" | fn = "AVG" then total += value
    if \have then do
      minimum = value
      maximum = value
      have = .true
    end
    else do
      if col \== .nil then do
        if col~compare(value, "<", minimum) then minimum = value
        if col~compare(value, ">", maximum) then maximum = value
      end
    end
  end
  if \have then return .nil
  select
    when fn = "SUM" then return total
    when fn = "AVG" then return sqlQuotient(total, count)
    when fn = "MIN" then return minimum
    when fn = "MAX" then return maximum
    otherwise return .nil
  end

::method applyProjection private
  use arg queryResult, projection, relation
  if projection = "*" then return queryResult
  specs = self~splitList(projection)
  outRows = .array~new
  do sourceRow over queryResult~rows
    values = .table~new
    do specText over specs
      spec = self~parseProjectionSpec(specText)
      if spec == .nil then return self~sqlFailure("Invalid projection: " || specText)
      expression = spec["expression"]
      evaluated = self~evaluateProjectionExpression(expression, sourceRow, relation)
      if \evaluated["ok"] then do
        if evaluated["error"] \== .nil then do
          failure = .DatabaseResult~new(.DatabaseOperationType~SELECT)
          return failure~fail(evaluated["error"], evaluated["message"])
        end
        if expression~translate~pos("SELECT ") > 0 then return self~sqlUnsupported("Scalar subquery expression is not implemented: " || expression)
        if self~findTopLevelArithmetic(expression, "*") = 0 then return self~sqlFailure("Unknown or ambiguous projection column: " || expression)
        return self~sqlUnsupported("Projection expression is not implemented: " || expression)
      end
      outputName = spec["alias"]
      if outputName = "" then do
        resolved = relation~resolve(expression)
        if resolved == .nil then outputName = expression
        else if expression~pos(".") > 0 then outputName = expression
        else outputName = resolved["sourceColumn"]
      end
      values[outputName] = evaluated["value"]
    end
    outRows~append(.DatabaseRow~new(values))
  end
  queryResult~rows = outRows
  queryResult~affectedRows = outRows~items
  return queryResult

::method evaluateProjectionExpression private
  use arg expression, sourceRow, relation
  expr = expression~strip
  do while expr~length >= 2
    if expr~left(1) \= "(" then leave
    if self~matchingParen(expr, 1) \= expr~length then leave
    expr = expr~substr(2, expr~length - 2)~strip
  end
  out = .table~new
  out["ok"] = .false
  upperExpr = expr~translate
  if upperExpr~startsWith("SELECT ") then return self~evaluateCorrelatedScalarSubquery(expr, sourceRow, relation)
  if upperExpr~startsWith("COALESCE(") & self~matchingParen(expr, 9) = expr~length then do      /* dev15: only when the function is the whole expression; CAST(N AS VARCHAR) || '!' goes on */
    open = expr~pos("(")
    if open = 0 then return out
    if self~matchingParen(expr, open) \= expr~length then return out
    args = self~splitList(expr~substr(open + 1, expr~length - open - 1))
    if args~items < 2 then return out
    do arg over args
      child = self~evaluateProjectionExpression(arg, sourceRow, relation)
      if \child["ok"] then return child
      if child["value"] \== .nil then do
        out["ok"] = .true
        out["value"] = child["value"]
        return out
      end
    end
    out["ok"] = .true
    out["value"] = .nil
    return out
  end
  if upperExpr~startsWith("NULLIF(") & self~matchingParen(expr, 7) = expr~length then do      /* dev15: only when the function is the whole expression; CAST(N AS VARCHAR) || '!' goes on */
    open = expr~pos("(")
    if open = 0 | self~matchingParen(expr, open) \= expr~length then return out
    args = self~splitList(expr~substr(open + 1, expr~length - open - 1))
    if args~items \= 2 then return out
    leftArg = self~evaluateProjectionExpression(args[1], sourceRow, relation)
    rightArg = self~evaluateProjectionExpression(args[2], sourceRow, relation)
    if \leftArg["ok"] | \rightArg["ok"] then return out
    out["ok"] = .true
    if leftArg["value"] == .nil then out["value"] = .nil
    else if rightArg["value"] \== .nil then do
      if self~compareScalarValues(leftArg["value"], rightArg["value"]) = 0 then out["value"] = .nil
      else out["value"] = leftArg["value"]
    end
    else out["value"] = leftArg["value"]
    return out
  end
  if upperExpr~startsWith("CASE ") then if self~arithmeticSplit(expr) = 0 then return self~evaluateCaseExpression(expr, sourceRow, relation)
  if upperExpr~startsWith("CAST(") & self~matchingParen(expr, 5) = expr~length then do      /* dev15: only when the function is the whole expression; CAST(N AS VARCHAR) || '!' goes on */
    open = expr~pos("(")
    if open = 0 | self~matchingParen(expr, open) \= expr~length then return out
    body = expr~substr(open + 1, expr~length - open - 1)~strip
    asPos = self~findTopLevelKeyword(" " || body, " AS ")
    if asPos = 0 then return out
    asPos -= 1
    childText = body~left(asPos - 1)~strip
    targetType = body~substr(asPos + 4)~strip~translate
    child = self~evaluateProjectionExpression(childText, sourceRow, relation)
    if \child["ok"] then return child
    out["ok"] = .true
    if child["value"] == .nil then out["value"] = .nil
    else if targetType = "VARCHAR" then do
      if .NoSQLUnicodeSupport~isUnicodeValue(child["value"]) then out["value"] = child["value"]
      else out["value"] = child["value"]~string
    end
    else do
      out["ok"] = .false
      return out
    end
    return out
  end
  /* v0.94: a function another package provides */
  open = expr~pos("(")
  if open > 1 then if .SQLFunctionRegistry~has(expr~left(open - 1)~strip) then if self~matchingParen(expr, open) = expr~length then do
    values = .array~new
    references = .array~new
    argText = expr~substr(open + 1, expr~length - open - 1)~strip
    if argText \= "" then do arg over self~splitList(argText)
      child = self~evaluateProjectionExpression(arg, sourceRow, relation)
      if \child["ok"] then return child
      values~append(child["value"])
      arg = arg~strip
      if verify(arg~translate, "ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789_.$#@") = 0 & \datatype(arg, "N") then references~append(arg)
      else references~append(.nil)
    end
    out["ok"] = .true
    out["value"] = .SQLFunctionRegistry~call(expr~left(open - 1)~strip, values, references)
    return out
  end
  /* dev14: CONCAT, TRIM, LTRIM, RTRIM, LEFT and RIGHT of a text */
  do fn over "CONCAT TRIM LTRIM RTRIM LEFT RIGHT"~makeArray(" ")
    prefix = fn || "("
    if \upperExpr~startsWith(prefix) then iterate
    if self~matchingParen(expr, prefix~length) \= expr~length then leave
    args = self~splitList(expr~substr(prefix~length + 1, expr~length - prefix~length - 1))
    given = .array~new
    do arg over args
      child = self~evaluateProjectionExpression(arg, sourceRow, relation)
      if \child["ok"] then return out
      given~append(child["value"])
    end
    wantedArgs = 1
    if fn = "CONCAT" | fn = "LEFT" | fn = "RIGHT" then wantedArgs = 2
    if fn = "CONCAT" then do; if given~items < 2 then return out; end
    else if given~items \= wantedArgs then return out
    out["ok"] = .true
    out["value"] = .nil
    do one over given
      if one == .nil then return out
    end
    texts = .array~new
    unicode = .false
    do one over given
      if .NoSQLUnicodeSupport~isUnicodeValue(one) then do; unicode = .true; texts~append(.NoSQLUnicodeSupport~raw(one)); end
      else texts~append(one~string)
    end
    select
      when fn = "CONCAT" then do; value = ""; do one over texts; value = value || one; end; end
      when fn = "TRIM" then value = texts[1]~strip
      when fn = "LTRIM" then value = texts[1]~strip("L")
      when fn = "RTRIM" then value = texts[1]~strip("T")
      otherwise do
        if \datatype(texts[2], "W") then do; out["ok"] = .false; return out; end
        if texts[2] < 0 then do; out["ok"] = .false; return out; end
        if unicode then do
          whole = .NoSQLUnicodeSupport~text(texts[1])
          if fn = "LEFT" then piece = whole~substr(1, texts[2])
          else piece = whole~substr(max(1, .NoSQLUnicodeSupport~characterLength(whole) - texts[2] + 1))
          out["value"] = piece
          return out
        end
        if fn = "LEFT" then value = texts[1]~left(min(texts[2], texts[1]~length))
        else value = texts[1]~right(min(texts[2], texts[1]~length))
      end
    end
    if unicode then out["value"] = .NoSQLUnicodeSupport~text(value)
    else out["value"] = value
    return out
  end
  if upperExpr~startsWith("LENGTH(") then do    /* dev15: LENGTH is CHARACTER_LENGTH */
    upperExpr = "CHAR_" || upperExpr
    expr = "CHAR_" || expr
  end
  do fn over "UPPER LOWER SUBSTR CHAR_LENGTH CHARACTER_LENGTH OCTET_LENGTH ST_SRID ST_GEOMETRYTYPE ST_X ST_Y ST_WITHIN ST_INTERSECTS"~makeArray(" ")
    prefix = fn || "("
    if upperExpr~startsWith(prefix) then do
      if self~matchingParen(expr, prefix~length) \= expr~length then leave
      argText = expr~substr(prefix~length + 1, expr~length - prefix~length - 1)
      args = self~splitList(argText)
      if fn = "UPPER" | fn = "LOWER" then do
        if args~items \= 1 then return out
        child = self~evaluateProjectionExpression(args[1], sourceRow, relation)
        if \child["ok"] then return out
        out["ok"] = .true
        if child["value"] == .nil then out["value"] = .nil
        else if .NoSQLUnicodeSupport~isUnicodeValue(child["value"]) then do
          if fn = "UPPER" then out["value"] = child["value"]~upper
          else out["value"] = child["value"]~lower
        end
        else if fn = "UPPER" then out["value"] = child["value"]~string~translate
        else out["value"] = translate(child["value"]~string, "abcdefghijklmnopqrstuvwxyz", "ABCDEFGHIJKLMNOPQRSTUVWXYZ")
        return out
      end
      if fn = "CHAR_LENGTH" | fn = "CHARACTER_LENGTH" | fn = "OCTET_LENGTH" then do
        if args~items \= 1 then return out
        child = self~evaluateProjectionExpression(args[1], sourceRow, relation)
        if \child["ok"] then return out
        out["ok"] = .true
        if fn = "OCTET_LENGTH" then out["value"] = .NoSQLUnicodeSupport~octetLength(child["value"])
        else out["value"] = .NoSQLUnicodeSupport~characterLength(child["value"])
        return out
      end
      if fn = "ST_SRID" | fn = "ST_GEOMETRYTYPE" | fn = "ST_X" | fn = "ST_Y" then do
        if args~items \= 1 then return out
        child = self~evaluateProjectionExpression(args[1], sourceRow, relation)
        if \child["ok"] then return child
        out["ok"] = .true
        if child["value"] == .nil then out["value"] = .nil
        else select
          when fn = "ST_SRID" then out["value"] = .NoSQLSpatialSupport~srid(child["value"])
          when fn = "ST_GEOMETRYTYPE" then out["value"] = .NoSQLSpatialSupport~geometryType(child["value"])
          when fn = "ST_X" then out["value"] = .NoSQLSpatialSupport~x(child["value"])
          when fn = "ST_Y" then out["value"] = .NoSQLSpatialSupport~y(child["value"])
          otherwise nop
        end
        return out
      end
      if fn = "ST_WITHIN" | fn = "ST_INTERSECTS" then do
        if args~items \= 2 then return out
        leftArg = self~evaluateProjectionExpression(args[1], sourceRow, relation)
        rightArg = self~evaluateProjectionExpression(args[2], sourceRow, relation)
        if \leftArg["ok"] | \rightArg["ok"] then return out
        out["ok"] = .true
        if leftArg["value"] == .nil | rightArg["value"] == .nil then out["value"] = .nil
        else if fn = "ST_WITHIN" then do
          if .NoSQLSpatialSupport~within(leftArg["value"], rightArg["value"]) then out["value"] = "TRUE"
          else out["value"] = "FALSE"
        end
        else do
          if .NoSQLSpatialSupport~intersects(leftArg["value"], rightArg["value"]) then out["value"] = "TRUE"
          else out["value"] = "FALSE"
        end
        return out
      end
      if fn = "SUBSTR" then do
        if args~items < 2 | args~items > 3 then return out
        valueArg = self~evaluateProjectionExpression(args[1], sourceRow, relation)
        startArg = self~evaluateProjectionExpression(args[2], sourceRow, relation)
        if \valueArg["ok"] | \startArg["ok"] then return out
        out["ok"] = .true
        if valueArg["value"] == .nil then do; out["value"] = .nil; return out; end
        if \datatype(startArg["value"]~string, "W") then do; out["ok"] = .false; return out; end
        if args~items = 2 then do
          if .NoSQLUnicodeSupport~isUnicodeValue(valueArg["value"]) then out["value"] = valueArg["value"]~substr(startArg["value"])
          else out["value"] = valueArg["value"]~string~substr(startArg["value"])
        end
        else do
          lenArg = self~evaluateProjectionExpression(args[3], sourceRow, relation)
          if \lenArg["ok"] then do; out["ok"] = .false; return out; end
          if \datatype(lenArg["value"]~string, "W") then do; out["ok"] = .false; return out; end
          if .NoSQLUnicodeSupport~isUnicodeValue(valueArg["value"]) then out["value"] = valueArg["value"]~substr(startArg["value"], lenArg["value"])
          else out["value"] = valueArg["value"]~string~substr(startArg["value"], lenArg["value"])
        end
        return out
      end
    end
  end
  concatPos = self~findTopLevelOperator(expr, "||")
  if concatPos > 0 then do
    left = self~evaluateProjectionExpression(expr~left(concatPos - 1), sourceRow, relation)
    right = self~evaluateProjectionExpression(expr~substr(concatPos + 2), sourceRow, relation)
    if \left["ok"] | \right["ok"] then do
      out["ok"] = .false
      return out
    end
    out["ok"] = .true
    if left["value"] == .nil | right["value"] == .nil then out["value"] = .nil
    else if .NoSQLUnicodeSupport~isUnicodeValue(left["value"]) then ,
      out["value"] = .NoSQLUnicodeSupport~text(.NoSQLUnicodeSupport~raw(left["value"]) || .NoSQLUnicodeSupport~raw(right["value"]))
    else if .NoSQLUnicodeSupport~isUnicodeValue(right["value"]) then ,
      out["value"] = .NoSQLUnicodeSupport~text(.NoSQLUnicodeSupport~raw(left["value"]) || .NoSQLUnicodeSupport~raw(right["value"]))
    else out["value"] = left["value"]~string || right["value"]~string
    return out
  end
  if expr~length >= 2 then do
    first = expr~left(1)
    last = expr~right(1)
    if first = "'" & last = "'" then do
      out["ok"] = .true
      out["value"] = self~unquote(expr)
      return out
    end
  end
  if datatype(expr, "N") then do
    out["ok"] = .true
    out["value"] = expr
    return out
  end
  if upperExpr = "NULL" then do
    out["ok"] = .true
    out["value"] = .nil
    return out
  end
  if upperExpr = "TRUE" | upperExpr = "FALSE" then do
    out["ok"] = .true
    out["value"] = upperExpr
    return out
  end
  resolved = relation~resolve(expr)
  if resolved \== .nil then do
    out["ok"] = .true
    out["value"] = sourceRow[resolved["physicalName"]]
    return out
  end
  /* dev20: one rule for the order, the one of parseValueExpression and parseValueTerm: * and / before + and -, and from the left
     to the right.  So the expression is parted at its LAST + or -, and only without one at its last * or /. */
  op = self~arithmeticSplit(expr)
  if op > 0 then do
    operator = expr~substr(op, 1)
    left = self~evaluateProjectionExpression(expr~left(op - 1), sourceRow, relation)
    right = self~evaluateProjectionExpression(expr~substr(op + 1), sourceRow, relation)
    if \left["ok"] | \right["ok"] then return out
    if left["value"] == .nil | right["value"] == .nil then value = .nil
    else do
      if \datatype(left["value"]~string, "N") | \datatype(right["value"]~string, "N") then return out
      select
        when operator == "+" then value = left["value"] + right["value"]
        when operator == "-" then value = left["value"] - right["value"]
        when operator == "*" then value = left["value"] * right["value"]
        otherwise do
          if right["value"] = 0 then return out
          value = sqlQuotient(left["value"], right["value"])
        end
      end
    end
    out["ok"] = .true
    out["value"] = value
    return out
  end
  /* dev20: a sign before a value, as in a predicate */
  if expr~length > 1 & pos(expr~left(1), "+-") > 0 then do
    child = self~evaluateProjectionExpression(expr~substr(2), sourceRow, relation)
    if \child["ok"] then return out
    value = child["value"]
    if value \== .nil then do
      if \datatype(value~string, "N") then return out
      if expr~left(1) == "-" then value = 0 - value
    end
    out["ok"] = .true
    out["value"] = value
    return out
  end
  out["ok"] = .false
  return out

/* dev20: the place of the operator that is worked out last, or 0.  Only operators between two values count: not the sign of a value
   (10 - -3), not the one in 1E-3, and nothing inside of quotes, parentheses, or CASE ... END. */
::method arithmeticSplit private
  use arg text
  if verify(text, "+-*/", "M") = 0 then return 0
  masked = self~maskQuoted(text)~translate
  word = "ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789_$#@."
  depth = 0; cases = 0; low = 0; high = 0; value = .false      /* value: does a value end just before this place? */
  i = 1
  do while i <= masked~length
    ch = masked~substr(i, 1)
    select
      when ch == " " then nop
      when text~substr(i, 1) == "'" | text~substr(i, 1) == '"' then do      /* a quoted text or name, to its end */
        quote = text~substr(i, 1)
        do forever
          e = text~pos(quote, i + 1)
          if e = 0 then return 0
          i = e
          if text~substr(i + 1, 1) \== quote then leave
          i += 1
        end
        value = .true
      end
      when ch == "(" then do; depth += 1; value = .false; end
      when ch == ")" then do; depth -= 1; value = .true; end
      when pos(ch, word) > 0 then do
        e = masked~verify(word, , i)
        if e = 0 then e = masked~length + 1
        w = masked~substr(i, e - i)
        if w~right(1) == "E" & w~length > 1 & e < masked~length then ,
          if datatype(w~left(w~length - 1), "N") & pos(masked~substr(e, 1), "+-") > 0 & datatype(masked~substr(e + 1, 1), "W") then do
            e = masked~verify("0123456789", , e + 1)
            if e = 0 then e = masked~length + 1
          end
        if w == "CASE" then cases += 1
        if w == "END" & cases > 0 then cases -= 1
        value = .true
        i = e - 1
      end
      when pos(ch, "+-*/") > 0 then do
        if value & depth = 0 & cases = 0 then if pos(ch, "+-") > 0 then low = i; else high = i
        value = .false
      end
      when ch == "?" then value = .true
      otherwise value = .false
    end
    i += 1
  end
  if low > 0 then return low
  return high

::method evaluateCaseExpression private
  use arg expression, sourceRow, relation
  out = .table~new
  out["ok"] = .false
  text = expression~strip
  upper = text~translate
  if \upper~startsWith("CASE ") then return out
  if \upper~endsWith(" END") then return out
  if text~length <= 9 then return out
  body = text~substr(6, text~length - 9)~strip
  -- v0.19 searched CASE: CASE WHEN predicate THEN value ... ELSE value END
  if body~translate~startsWith("WHEN ") then do
    tail = body~substr(6)~strip
    do forever
      thenPos = self~findTopLevelKeyword(tail, " THEN ")
      if thenPos = 0 then return out
      conditionText = tail~left(thenPos - 1)~strip
      afterThen = tail~substr(thenPos + 6)~strip
      nextWhen = self~findTopLevelKeyword(afterThen, " WHEN ")
      elsePos = self~findTopLevelKeyword(afterThen, " ELSE ")
      boundary = 0; boundaryKind = ""
      if nextWhen > 0 then do; boundary = nextWhen; boundaryKind = "WHEN"; end
      if elsePos > 0 then if boundary = 0 | elsePos < boundary then do; boundary = elsePos; boundaryKind = "ELSE"; end
      if boundary = 0 then resultText = afterThen~strip
      else resultText = afterThen~left(boundary - 1)~strip
      if self~findScalarSubqueryOpen(conditionText) > 0 then do
        boundCondition = self~bindScalarSubqueries(conditionText, sourceRow, relation)
        if boundCondition == .nil then return out
        conditionText = boundCondition
      end
      predicate = .SQLPredicateParser~new~parse(conditionText)
      if predicate == .nil then return out
      if \self~normalizeSinglePredicate(predicate, relation) then return out
      if predicate~evaluate(sourceRow, relation) == .true then return self~evaluateProjectionExpression(resultText, sourceRow, relation)
      if boundary = 0 then do; out["ok"] = .true; out["value"] = .nil; return out; end
      if boundaryKind = "ELSE" then return self~evaluateProjectionExpression(afterThen~substr(boundary + 6)~strip, sourceRow, relation)
      tail = afterThen~substr(boundary + 6)~strip
    end
  end
  firstWhen = self~findTopLevelKeyword(body, " WHEN ")
  if firstWhen = 0 then return out
  operandText = body~left(firstWhen - 1)~strip
  operand = self~evaluateProjectionExpression(operandText, sourceRow, relation)
  if \operand["ok"] then return out
  tail = body~substr(firstWhen + 6)~strip
  do forever
    thenPos = self~findTopLevelKeyword(tail, " THEN ")
    if thenPos = 0 then return out
    whenText = tail~left(thenPos - 1)~strip
    whenValue = self~evaluateProjectionExpression(whenText, sourceRow, relation)
    if \whenValue["ok"] then return out
    afterThen = tail~substr(thenPos + 6)~strip
    nextWhen = self~findTopLevelKeyword(afterThen, " WHEN ")
    elsePos = self~findTopLevelKeyword(afterThen, " ELSE ")
    boundary = 0
    boundaryKind = ""
    if nextWhen > 0 then do
      boundary = nextWhen
      boundaryKind = "WHEN"
    end
    if elsePos > 0 then do
      if boundary = 0 | elsePos < boundary then do
        boundary = elsePos
        boundaryKind = "ELSE"
      end
    end
    if boundary = 0 then resultText = afterThen~strip
    else resultText = afterThen~left(boundary - 1)~strip
    if self~compareScalarValues(operand["value"], whenValue["value"]) = 0 then do
      resultValue = self~evaluateProjectionExpression(resultText, sourceRow, relation)
      return resultValue
    end
    if boundary = 0 then do
      out["ok"] = .true
      out["value"] = .nil
      return out
    end
    if boundaryKind = "ELSE" then do
      elseText = afterThen~substr(boundary + 6)~strip
      elseValue = self~evaluateProjectionExpression(elseText, sourceRow, relation)
      return elseValue
    end
    tail = afterThen~substr(boundary + 6)~strip
  end

::method findTopLevelOperator private
  use arg text, wanted
  depth = 0
  quote = ""
  i = 1
  do while i <= text~length - wanted~length + 1
    ch = text~substr(i,1)
    if quote \= "" then do
      if ch = quote then do
        if i < text~length then do
          if text~substr(i + 1,1) = quote then i += 1
          else quote = ""
        end
        else quote = ""
      end
    end
    else if ch = "'" | ch = '"' then quote = ch
    else if ch = "(" then depth += 1
    else if ch = ")" then depth -= 1
    else if depth = 0 then do
      if text~substr(i, wanted~length) = wanted then return i
    end
    i += 1
  end
  return 0

::method findTopLevelArithmetic private
  use arg text, wanted
  depth = 0
  quote = ""
  i = 1
  do while i <= text~length
    ch = text~substr(i,1)
    if quote \= "" then do
      if ch = quote then do
        if i < text~length then do
          if text~substr(i + 1,1) = quote then i += 1
          else quote = ""
        end
        else quote = ""
      end
    end
    else if ch = "'" | ch = '"' then quote = ch
    else if ch = "(" then depth += 1
    else if ch = ")" then depth -= 1
    else if depth = 0 then do
      if ch = wanted then return i
    end
    i += 1
  end
  return 0

::method findScalarSubqueryOpen private
  use arg text
  upper = self~maskQuoted(text)~translate     /* dev18: not inside a quoted text */
  start = 1
  do forever
    pos = upper~pos("(", start)
    if pos = 0 then return 0
    i = pos + 1
    do while i <= upper~length & upper~substr(i,1) = " "
      i += 1
    end
    if upper~substr(i,7) = "SELECT " | upper~substr(i,6) = "SELECT" then return pos
    start = pos + 1
  end

/* Each subquery in parentheses that gives one value by itself becomes that value (dev18).  One that fails by
   itself (it needs the outer row) is left as it is, and so are all behind it: the caller says what it always said. */
::method bindFreeScalarSubqueries private
  use arg text
  out = .table~new
  work = text
  from = 1
  do forever
    masked = self~maskQuoted(work)~translate
    pos = 0
    start = from
    do forever
      p = masked~pos("(", start)
      if p = 0 then leave
      i = p + 1
      do while i <= masked~length & masked~substr(i, 1) = " "; i += 1; end
      if masked~substr(i, 7) = "SELECT " then do; pos = p; leave; end
      start = p + 1
    end
    if pos = 0 then leave
    close = self~matchingParen(work, pos)
    if close = 0 then leave
    inner = work~substr(pos + 1, close - pos - 1)~strip
    sub = self~executeSelect(inner)
    if sub~status \= .Error~SUCCESS then leave
    if sub~rows~items > 1 then do; out["error"] = self~sqlFailure("A subquery that stands for one value gave" sub~rows~items "rows"); return out; end
    if sub~rows~items = 0 then literal = "NULL"
    else do
      vs = sub~rows[1]~values
      if vs~items \= 1 then do; out["error"] = self~sqlFailure("A subquery that stands for one value gave" vs~items "columns"); return out; end
      do k over vs; literal = self~sqlLiteralForDynamicValue(vs[k]); end
    end
    work = work~left(pos - 1) || literal || work~substr(close + 1)
    from = pos + literal~length
  end
  out["text"] = work
  return out

::method bindScalarSubqueries private
  use arg text, outerRow, outerRelation
  work = text
  do forever
    pos = self~findScalarSubqueryOpen(work)
    if pos = 0 then leave
    close = self~matchingParen(work, pos)
    if close = 0 then return .nil
    inner = work~substr(pos + 1, close - pos - 1)~strip
    scalar = self~evaluateCorrelatedScalarSubquery(inner, outerRow, outerRelation)
    if \scalar["ok"] then return .nil
    literal = self~sqlLiteralForDynamicValue(scalar["value"])
    work = work~left(pos - 1) || literal || work~substr(close + 1)
  end
  return work

::method sqlLiteralForDynamicValue private
  use arg value
  if value == .nil then return "NULL"
  text = value~string
  if datatype(text, "N") then return text
  upper = text~translate
  if upper = "TRUE" | upper = "FALSE" then return upper
  return "'" || text~changeStr("'", "''") || "'"

::method evaluateCorrelatedScalarSubquery private
  use arg subqueryText, outerRow, outerRelation
  out = .table~new
  boundText = self~bindOuterReferences(subqueryText, outerRow, outerRelation)
  subRs = self~executeSelect(boundText)
  if subRs~status \= .Error~SUCCESS then do
    out["ok"] = .false
    out["error"] = subRs~error
    out["message"] = subRs~message
    return out
  end
  if subRs~rows~items = 0 then do
    out["ok"] = .true
    out["value"] = .nil
    return out
  end
  if subRs~rows~items > 1 then do
    out["ok"] = .false
    out["error"] = .Error~DATABASEERROR
    out["message"] = "Scalar subquery returned more than one row"
    return out
  end
  row = subRs~rows[1]
  keys = .array~new
  do key over row~values
    keys~append(key)
  end
  if keys~items \= 1 then do
    out["ok"] = .false
    out["error"] = .Error~DATABASEERROR
    out["message"] = "Scalar subquery must return exactly one column"
    return out
  end
  out["ok"] = .true
  out["value"] = row[keys[1]]
  return out

::method bindOuterReferences private
  use arg text, outerRow, outerRelation
  out = ""
  quote = ""
  i = 1
  do while i <= text~length
    ch = text~substr(i,1)
    if quote \= "" then do
      out ||= ch
      if ch = quote then do
        if i < text~length then do
          if text~substr(i + 1,1) = quote then do
            out ||= quote
            i += 2
            iterate
          end
        end
        quote = ""
      end
      i += 1
      iterate
    end
    if ch = "'" | ch = '"' then do
      quote = ch
      out ||= ch
      i += 1
      iterate
    end
    if self~isIdentifierChar(ch) then do
      start = i
      do while i <= text~length
        if \self~isIdentifierChar(text~substr(i,1)) then leave
        i += 1
      end
      token = text~substr(start, i - start)
      if token~pos(".") > 0 then do
        resolved = outerRelation~resolve(token)
        if resolved \== .nil then do
          value = outerRow[resolved["physicalName"]]
          out ||= self~sqlLiteralForBoundValue(value, resolved["column"])
          iterate
        end
      end
      out ||= token
      iterate
    end
    out ||= ch
    i += 1
  end
  return out

::method isIdentifierChar private
  use arg ch
  if ch = "" then return .false
  if datatype(ch, "A") then return .true
  if datatype(ch, "N") then return .true
  if ch = "_" | ch = "." then return .true
  return .false

::method sqlLiteralForBoundValue private
  use arg value, column
  if value == .nil then return "NULL"
  typeName = "UNKNOWN"
  if column \== .nil then typeName = column~type
  if typeName = "INTEGER" | typeName = "DECIMAL" then return value~string
  if typeName = "BOOLEAN" then do
    upper = value~string~translate
    if upper = "TRUE" | upper = "1" then return "TRUE"
    return "FALSE"
  end
  return "'" || value~string~changeStr("'", "''") || "'"

/* The rows of a SELECT go into a table (dev15).  Each item of the SELECT gets a name of ours, so that the values
   are taken in their order; * is the columns of the one table behind FROM. */
::method defaultValue private                /* -> the value, or a failed result */
  use strict arg column
  text = self~bareDefault(column~default)
  select case text~upper
    when "CURRENT_DATE" then return .DateTime~new~isoDate~left(10)
    when "CURRENT_TIME" then return .DateTime~new~normalTime
    when "CURRENT_TIMESTAMP" then return .DateTime~new~isoDate~left(19)~translate(" ", "T")
    otherwise nop
  end
  if \self~isComputedValue(text, .nil) then return self~literal(text)
  e = self~evaluateProjectionExpression(text, .table~new, .SQLNoColumns~new); if e["ok"] then return e["value"]; return self~sqlUnsupported("The DEFAULT of" column~name "cannot be computed:" text)
::method bareDefault private                 /* without the parentheses around all of it, as a SQLite file has them */
  use strict arg text
  do while text~left(1) == "("; if self~matchingParen(text, 1) \= text~length then leave; text = text~substr(2, text~length - 2)~strip; end; return text
::method executeInsertSelect private
  use arg tableName, t, cols, selectText, absent = (.array~new)
  fromPos = self~findTopLevelKeyword(selectText, " FROM ")
  if fromPos = 0 then return self~sqlFailure("SELECT requires FROM")
  projection = selectText~substr(8, fromPos - 8)~strip
  tail = selectText~substr(fromPos)
  prefix = ""
  if projection~translate~startsWith("DISTINCT ") then do
    prefix = "DISTINCT "
    projection = projection~substr(10)~strip
  end
  items = .array~new
  if projection = "*" then do
    sourceName = tail~strip~word(2)
    upperTail = " " || tail~translate || " "
    if upperTail~pos(" JOIN ") > 0 | sourceName~pos(",") > 0 | tail~strip~word(3) = "," then return self~sqlUnsupported("INSERT ... SELECT * from more than one table is not implemented: name the columns")
    source = self~engine~table(sourceName)
    if source == .nil then return self~sqlFailure("Table not found: " || sourceName)
    do name over source~definition~columnNames
      items~append(name)
    end
  end
  else do specText over self~splitList(projection)
    spec = self~parseProjectionSpec(specText)
    if spec == .nil then return self~sqlFailure("Invalid projection: " || specText)
    items~append(spec["expression"])
  end
  if cols~items \= items~items then return self~sqlFailure("INSERT column/value count mismatch")
  do c over absent      /* a literal or a computed value: once for the statement */
    v = self~defaultValue(c); if v~isA(.DatabaseResult) then return v; cols~append(c~name); if v == .nil then items~append("NULL"); else items~append("'" || v~string~changeStr("'", "''") || "'")
  end
  named = ""
  do i = 1 to items~items
    if i > 1 then named = named || ", "
    named = named || items[i] || " AS NSQ_" || i
  end
  source = self~executeSelect("SELECT " || prefix || named || " " || tail)
  if source~status \= .Error~SUCCESS then return source
  rows = .array~new
  do sourceRow over source~rows
    values = sourceRow~values
    row = .table~new
    do i = 1 to cols~items
      row[cols[i]] = values["NSQ_" || i]
    end
    tooLong = self~fitValues(t~definition, row)
    if tooLong \== .nil then return tooLong
    rows~append(row)
  end
  if rows~items = 0 then do
    rs = .DatabaseResult~new(.DatabaseOperationType~INSERT)
    rs~affectedRows = 0
    return rs
  end
  if rows~items = 1 then return self~engine~insert(tableName, rows[1])
  return self~engine~insertMany(tableName, rows)

::method parseProjectionSpec private
  use arg text
  item = text~strip
  out = .table~new
  upper = item~translate
  /* dev15: the AS that names the item stands outside of parentheses and quotes; CAST(N AS VARCHAR) has none */
  asPos = 0
  search = " " || item
  from = 1
  do forever
    p = self~findTopLevelKeyword(search~substr(from), " AS ")
    if p = 0 then leave
    asPos = from + p - 2
    from = from + p
  end
  if asPos > 0 then do
    expression = item~left(asPos - 1)~strip
    alias = item~substr(asPos + 4)~strip
    if expression = "" | alias = "" then return .nil
    if alias~space~words \= 1 then return .nil
    out["expression"] = expression
    out["alias"] = alias
    return out
  end
  if item~space~words \= 1 then do
    itemUpper = item~translate
    if itemUpper~startsWith("CASE ") then do
      if \itemUpper~endsWith(" END") then return .nil
    end
    else do
      /* dev15: an item of several words is an expression when it is one: texts joined, arithmetic, a function call
         (any, not six of them), a subquery in parentheses, or a quoted text.  Else its last word names it:
         SELECT NAME N2. */
      expressionForm = .false
      if self~isOneQuotedText(item) then expressionForm = .true
      else if self~findTopLevelOperator(item, "||") > 0 then expressionForm = .true
      else if self~findTopLevelArithmetic(item, "*") > 0 | self~findTopLevelArithmetic(item, "+") > 0 | ,
              self~findTopLevelArithmetic(item, "-") > 0 | self~findTopLevelArithmetic(item, "/") > 0 then expressionForm = .true
      else do
        open = item~pos("(")
        if open > 0 then if self~matchingParen(item, open) = item~length then expressionForm = .true
      end
      if \expressionForm then do
        lastBlank = item~lastPos(" ")
        alias = item~substr(lastBlank + 1)
        expression = item~left(lastBlank - 1)~strip
        if verify(alias~translate, "ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789_$#@") \= 0 then return .nil
        if datatype(alias~left(1), "W") then return .nil
        whole = .false
        if expression~words = 1 then whole = .true
        else if self~isOneQuotedText(expression) then whole = .true
        else do
          open = expression~pos("(")
          if open > 0 then if self~matchingParen(expression, open) = expression~length then whole = .true
        end
        if \whole then return .nil
        out["expression"] = expression
        out["alias"] = alias
        return out
      end
    end
  end
  out["expression"] = item
  out["alias"] = ""
  return out

::method executeInsert private
  use arg text
  tableStart = wordindex(text, 3)
  if tableStart = 0 then return self~sqlFailure("INSERT requires table name")
  rest = text~substr(tableStart)~strip

  -- Both standard INSERT forms are native grammar:
  --   INSERT INTO table (a,b) VALUES (...)
  --   INSERT INTO table VALUES (...)
  -- Only grammar whitespace is skipped; quoted value contents are untouched.
  tableEnd = 1
  do while tableEnd <= rest~length
    ch = rest~substr(tableEnd, 1)
    if self~isSQLWhitespace(ch) | ch = "(" then leave
    tableEnd += 1
  end
  tableName = rest~left(tableEnd - 1)~strip
  if tableName = "" then return self~sqlFailure("INSERT requires table name")

  t = self~engine~table(tableName)
  if t == .nil then return self~sqlFailure("Table not found: " || tableName)

  pos = self~skipSQLWhitespace(rest, tableEnd)
  cols = .array~new

  if pos <= rest~length then do
    if rest~substr(pos, 1) = "(" then do
      closeCols = self~matchingParen(rest, pos)
      if closeCols = 0 then return self~sqlFailure("INSERT has unmatched column list")
      columnsText = rest~substr(pos + 1, closeCols - pos - 1)
      cols = self~trimmedList(columnsText)
      if cols~items = 0 then return self~sqlFailure("INSERT requires at least one column")
      pos = self~skipSQLWhitespace(rest, closeCols + 1)
    end
    else do
      do columnName over t~definition~columnNames
        cols~append(columnName)
      end
    end
  end

  if pos > rest~length then return self~sqlFailure("INSERT requires VALUES")
  absent = .array~new      /* dev23: a column that is not named gets its DEFAULT */
  do c over t~definition~columns; if \c~hasMethod("DEFAULT") then leave; if c~default == .nil then iterate; named = .false; do x over cols; if x~caselessEquals(c~name) then do; named = .true; leave; end; end; if \named then absent~append(c); end
  if rest~substr(pos)~space~upper == "DEFAULT VALUES" then do; cols = .array~new; do c over t~definition~columnNames; cols~append(c); end; absent = .array~new; l = .array~new; do cols~items; l~append("DEFAULT"); end; rest = "VALUES (" || l~makeString("L", ", ") || ")"; pos = 1; end
  /* dev15: INSERT INTO table [(columns)] SELECT ... */
  if rest~substr(pos, 7)~caselessEquals("SELECT ") then return self~executeInsertSelect(tableName, t, cols, rest~substr(pos), absent)
  if pos + 5 > rest~length then return self~sqlFailure("INSERT requires VALUES")
  if \rest~substr(pos, 6)~caselessEquals("VALUES") then return self~sqlFailure("INSERT requires VALUES")
  afterValues = pos + 6
  if afterValues <= rest~length then do
    nextCh = rest~substr(afterValues, 1)
    if \self~isSQLWhitespace(nextCh) & nextCh \= "(" then return self~sqlFailure("INSERT requires VALUES")
  end

  pos = self~skipSQLWhitespace(rest, afterValues)
  if pos > rest~length then return self~sqlFailure("INSERT requires at least one VALUES tuple")

  rows = .array~new
  do while pos <= rest~length
    if rest~substr(pos, 1) \= "(" then return self~sqlFailure("VALUES requires parenthesized tuple")
    closeValues = self~matchingParen(rest, pos)
    if closeValues = 0 then return self~sqlFailure("VALUES has unmatched '('")
    valuesText = rest~substr(pos + 1, closeValues - pos - 1)
    vals = self~splitList(valuesText)
    if cols~items \= vals~items then return self~sqlFailure("INSERT column/value count mismatch")
    do i = 1 to cols~items; if vals[i]~strip~upper == "DEFAULT" then do; c = t~definition~column(cols[i]); v = .nil; if c \== .nil then if c~hasMethod("DEFAULT") then if c~default \== .nil then v = self~defaultValue(c); if v~isA(.DatabaseResult) then return v; if v == .nil then v = "NULL"; else v = "'" || v~string~changeStr("'", "''") || "'"; vals[i] = v; end; end      /* dev23: this was the text DEFAULT */

    row = .table~new
    do c over absent; v = self~defaultValue(c); if v~isA(.DatabaseResult) then return v; row[c~name] = v; end
    do i = 1 to cols~items
      /* dev14: a value that is computed is computed.  Before, its words were kept as the value. */
      candidate = vals[i]~strip
      if self~isComputedValue(candidate, .nil) then do
        evaluated = self~evaluateProjectionExpression(candidate, .table~new, .SQLNoColumns~new)
        if \evaluated["ok"] then return self~sqlUnsupported("INSERT value expression is not implemented: " || candidate)
        row[cols[i]] = evaluated["value"]
      end
      else row[cols[i]] = self~literal(candidate)
    end
    tooLong = self~fitValues(t~definition, row)
    if tooLong \== .nil then return tooLong
    rows~append(row)

    pos = self~skipSQLWhitespace(rest, closeValues + 1)
    if pos <= rest~length then do
      if rest~substr(pos, 1) \= "," then return self~sqlFailure("Unexpected INSERT trailing input")
      pos = self~skipSQLWhitespace(rest, pos + 1)
      if pos > rest~length then return self~sqlFailure("INSERT requires VALUES tuple after ','")
    end
  end

  if rows~items = 0 then return self~sqlFailure("INSERT requires at least one VALUES tuple")
  if rows~items = 1 then return self~engine~insert(tableName, rows[1])
  return self~engine~insertMany(tableName, rows)

::method executeUpdateFrom private
  use arg targetText, setText, fromText, whereText

  targetRef = self~parseTableRef(targetText)
  if targetRef == .nil then return self~sqlParseFailure("Invalid UPDATE target table reference")
  sourceRef = self~parseTableRef(fromText)
  if sourceRef == .nil then return self~sqlParseFailure("Invalid UPDATE FROM table reference")

  if sourceRef["alias"]~caselessEquals(targetText~strip) & \sourceRef["alias"]~caselessEquals(sourceRef["table"]) | (sourceRef["table"]~caselessEquals(targetText~strip) & sourceRef["alias"]~caselessEquals(targetText~strip)) then do      /* dev23: UPDATE W SET ... FROM T W: the target is the table of FROM itself */
    l = self~splitList(setText); do i = 1 to l~items; parse value l[i] with n "=" v; n = n~strip; if n~left(targetText~strip~length + 1)~caselessEquals(targetText~strip".") then l[i] = n~substr(targetText~strip~length + 2) "=" v; end
    one = "UPDATE" sourceRef["table"]; if \sourceRef["table"]~caselessEquals(sourceRef["alias"]) then one = one sourceRef["alias"]; one = one "SET" l~makeString("L", ", "); if whereText \= "" then one = one "WHERE" whereText; return self~executeUpdate(one)
  end
  targetObj = self~engine~table(targetRef["table"])
  if targetObj == .nil then return self~sqlFailure("Table not found: " || targetRef["table"])
  sourceObj = self~engine~table(sourceRef["table"])
  if sourceObj == .nil then return self~sqlFailure("Table not found: " || sourceRef["table"])

  entries = .array~new
  targetEntry = .table~new
  targetEntry["table"] = targetObj
  targetEntry["definition"] = targetObj~definition
  targetEntry["alias"] = targetRef["alias"]
  sourceEntry = .table~new
  sourceEntry["table"] = sourceObj
  sourceEntry["definition"] = sourceObj~definition
  sourceEntry["alias"] = sourceRef["alias"]
  entries~append(targetEntry)
  entries~append(sourceEntry)
  relation = .SQLAliasRelationDefinition~new(entries)

  assignments = .array~new
  do item over self~splitList(setText)
    p = self~parseEquals(item)
    if p == .nil then return self~sqlFailure("Invalid SET assignment")
    targetColumn = targetObj~definition~canonicalColumn(p[1])
    if targetColumn == .nil then if p[1]~pos(".") > 0 then if p[1]~left(p[1]~lastPos(".") - 1)~strip~caselessEquals(targetText~strip~word(targetText~strip~words)) then targetColumn = targetObj~definition~canonicalColumn(p[1]~substr(p[1]~lastPos(".") + 1)~strip)      /* dev23: UPDATE T SET T.N = ... FROM T */
    if targetColumn == .nil then do
      resolvedTarget = relation~resolve(p[1])
      if resolvedTarget == .nil then return self~sqlParseFailure("Unknown UPDATE target column: " || p[1])
      if \resolvedTarget["alias"]~caselessEquals(targetRef["alias"]) then return self~sqlParseFailure("UPDATE SET may assign only target-table columns")
      targetColumn = resolvedTarget["sourceColumn"]
    end
    spec = .table~new
    spec["column"] = targetColumn
    spec["expression"] = item~substr(item~pos("=") + 1)~strip      /* dev22: with its quotes: a text was taken for a column */
    assignments~append(spec)
  end

  predicate = .nil
  if whereText \= "" then do
    predicate = .SQLPredicateParser~new~parse(whereText)
    if predicate == .nil then return self~sqlParseFailure("Invalid UPDATE FROM WHERE predicate")
  end

  targetRows = targetObj~readRows
  sourceRows = sourceObj~readRows
  affected = 0

  do targetRaw over targetRows
    targetQualified = self~qualifiedAliasRow(targetEntry, targetRaw)
    matchedCombined = .nil
    matchCount = 0

    do sourceRaw over sourceRows
      values = targetQualified~values~copy
      do col over sourceObj~definition~columns
        values[sourceRef["alias"] || "." || col~name] = sourceRaw[col~name]
      end
      combined = .DatabaseRow~new(values)

      matched = .true
      if predicate \== .nil then matched = (predicate~evaluate(combined, relation) == .true)
      if matched then do
        matchCount += 1
        if matchCount > 1 then return self~sqlUnsupported("UPDATE FROM produced multiple source matches for one target row")
        matchedCombined = combined
      end
    end

    if matchCount = 0 then iterate

    newValues = .table~new
    do spec over assignments
      evaluated = self~evaluateProjectionExpression(spec["expression"], matchedCombined, relation)
      if \evaluated["ok"] then return self~sqlUnsupported("UPDATE FROM assignment expression is not implemented: " || spec["expression"])
      newValues[spec["column"]] = evaluated["value"]
    end

    pkPredicate = .nil
    do pkName over targetObj~definition~primaryKey
      piece = .SQLComparisonPredicate~new(pkName, "=", targetRaw[pkName])
      if pkPredicate == .nil then pkPredicate = piece
      else pkPredicate = .SQLLogicalPredicate~new("AND", pkPredicate, piece)
    end
    if pkPredicate == .nil then return self~sqlUnsupported("UPDATE FROM requires a primary key on the target table")

    one = self~engine~updateWhere(targetRef["table"], pkPredicate, newValues)
    if one~status \= .Error~SUCCESS then return one
    affected += one~affectedRows
  end

  rs = .DatabaseResult~new(.DatabaseOperationType~UPDATE)
  rs~affectedRows = affected
  rs~accessPath = "UPDATE_FROM_NESTED_LOOP"
  return rs

::method executeUpdate private
  use arg text
  rest = text~substr(8)~strip
  setPos = self~findTopLevelKeyword(" " || rest, " SET ")
  if setPos = 0 then return self~sqlFailure("UPDATE requires SET")
  setPos -= 1
  targetText = rest~left(setPos - 1)~strip
  afterSet = rest~substr(setPos + 5)~strip

  wherePos = self~findTopLevelKeyword(" " || afterSet, " WHERE ")
  if wherePos > 0 then do
    wherePos -= 1
    beforeWhere = afterSet~left(wherePos - 1)~strip
    whereText = afterSet~substr(wherePos + 7)~strip
    if whereText = "" then return self~sqlParseFailure("WHERE requires a predicate")
  end
  else do
    beforeWhere = afterSet
    whereText = ""
  end

  fromPos = self~findTopLevelKeyword(" " || beforeWhere, " FROM ")
  if fromPos > 0 then do
    fromPos -= 1
    setText = beforeWhere~left(fromPos - 1)~strip
    fromText = beforeWhere~substr(fromPos + 6)~strip
    if setText = "" then return self~sqlParseFailure("UPDATE requires SET assignments")
    if fromText = "" then return self~sqlParseFailure("UPDATE FROM requires a source table")
    return self~executeUpdateFrom(targetText, setText, fromText, whereText)
  end

  tableName = targetText
  setText = beforeWhere
  if setText~upper~pos("DEFAULT") > 0 then do      /* dev23: SET A = DEFAULT kept the text DEFAULT */
    known = self~engine~table(tableName~word(1)); l = self~splitList(setText); found = .false
    if known \== .nil then do i = 1 to l~items; parse value l[i] with n "=" v; if v~strip~upper \== "DEFAULT" then iterate; c = known~definition~column(n~strip~substr(n~strip~lastPos(".") + 1)); if c == .nil then iterate; v = .nil; if c~hasMethod("DEFAULT") then if c~default \== .nil then v = self~defaultValue(c); if v~isA(.DatabaseResult) then return v; if v == .nil then v = "NULL"; else v = "'" || v~string~changeStr("'", "''") || "'"; l[i] = n "=" v; found = .true; end
    if found then do; setText = l~makeString("L", ", "); text = "UPDATE" targetText "SET" setText; if whereText \= "" then text = text "WHERE" whereText; end
  end
  changed = self~changeGeneral(text, "UPDATE", tableName, setText, whereText)      /* dev22 */
  if changed \== .nil then return changed

  -- Preserve the established literal fast path where possible.
  expressionAssignments = .array~new
  literalAssignments = .table~new
  hasExpression = .false
  updDefinition = .nil
  updObject = self~engine~table(tableName)
  if updObject \== .nil then updDefinition = updObject~definition
  do item over self~splitList(setText)
    p = self~parseEquals(item)
    if p == .nil then return self~sqlFailure("Invalid SET assignment")
    spec = .table~new
    -- parseEquals historically unquotes the RHS. Preserve the original
    -- quoted RHS here so '-' or '*' inside a TEXT literal cannot be mistaken
    -- for arithmetic. Keep literal values unquoted at the storage seam.
    candidate = item~substr(item~pos("=") + 1)~strip
    spec["column"] = p[1]
    spec["expression"] = candidate
    expressionAssignments~append(spec)
    lit = self~literal(candidate)
    numericLiteral = (candidate~left(1) = "-" & datatype(candidate, "N"))
    /* dev14: also a text that is put together, a function and another column are computed.  Before, only
       arithmetic and a subquery were, and the words of everything else were kept as the value. */
    spec["computed"] = self~isComputedValue(candidate, updDefinition)
    spec["literal"] = lit
    if spec["computed"] then hasExpression = .true
    else literalAssignments[p[1]] = lit
  end
  if \hasExpression & self~findScalarSubqueryOpen(whereText) = 0 then do
    predicate = .nil
    if whereText \= "" then do
      predicate = .SQLPredicateParser~new~parse(whereText)
      /* dev8: qualified references (T.N IN (...)) resolve as in SELECT */
      updTable = self~engine~table(tableName)
      if updTable \== .nil then self~normalizeSinglePredicate(predicate, .SQLRelationDefinition~new(updTable~definition, tableName))
    end
    if updDefinition \== .nil then do
      tooLong = self~fitValues(updDefinition, literalAssignments)
      if tooLong \== .nil then return tooLong
    end
    return self~engine~updateWhere(tableName, predicate, literalAssignments)
  end

  t = self~engine~table(tableName)
  if t == .nil then return self~sqlFailure("Table not found: " || tableName)
  relation = .SQLRelationDefinition~new(t~definition, tableName)
  return self~runUpdatePlan(tableName, t, .SQLComputedUpdate~new(self, t~definition, relation, whereText, expressionAssignments))

::method runUpdatePlan private
  use strict arg tableName, t, plan
  affected = 0
  /* dev15: where the engine can change all rows in one pass, each row gets what was computed from the row as it was.
     Then rows may take each other's content (SET A = B, B = A), a key may move over another (SET N = N + 1), and
     a table needs no key.  A failure in any row leaves the table as it was. */
  if self~engine~hasMethod("UPDATECOMPUTED") then do
    one = self~engine~updateComputed(tableName, plan)
    if one \== .nil then do
      if plan~failure \== .nil then return plan~failure
      return one
    end
  end
  rows = t~readRows
  do row over rows
    values = self~computedRowValues(plan, row)
    if plan~failure \== .nil then return plan~failure
    if values == .nil then iterate
    pkPredicate = .nil
    do pkName over t~definition~primaryKey
      piece = .SQLComparisonPredicate~new(pkName, "=", row[pkName])
      if pkPredicate == .nil then pkPredicate = piece
      else pkPredicate = .SQLLogicalPredicate~new(pkPredicate, "AND", piece)
    end
    if pkPredicate == .nil then do            /* dev14: without a primary key the row is found by all that it holds */
      if \var("unkeyed") then unkeyed = .array~new
      unkeyed~append(.array~of(row, values))
      iterate
    end
    one = self~engine~updateWhere(tableName, pkPredicate, values)
    if one~status \= .Error~SUCCESS then return one
    affected += one~affectedRows
  end
  if var("unkeyed") then do
    one = self~updateUnkeyedRows(tableName, t, unkeyed)
    if one~status \= .Error~SUCCESS then return one
    affected += one~affectedRows
  end
  rs = .DatabaseResult~new(.DatabaseOperationType~UPDATE)
  rs~affectedRows = affected
  return rs

/* One row of a computed UPDATE: -> .nil when WHERE does not take the row, else column -> value.
   A failure is left in the plan (dev15: out of executeUpdate, so that the engine's one pass can ask too). */
::method computedRowValues
  use arg plan, row
  if plan~isA(.SQLGeneralUpdate) then do      /* dev22 */
    values = plan~rowValues(row); if values == .nil then return .nil
    tooLong = self~fitValues(plan~definition, values); if tooLong \== .nil then do; plan~failure = tooLong; return .nil; end
    return values
  end
  relation = plan~relation
  whereText = plan~whereText
  if whereText \= "" then do
    /* dev8: IN (SELECT ...) expands first; only a remaining scalar
       subquery is bound per row, as in DELETE. */
    expanded = self~expandSetSubqueryPredicates(whereText)
    if expanded["error"] \== .nil | self~findScalarSubqueryOpen(expanded["text"]) > 0 then do
      boundWhere = self~bindScalarSubqueries(whereText, row, relation)
      if boundWhere == .nil then do; plan~failure = self~sqlUnsupported("Correlated scalar subquery in UPDATE WHERE could not be evaluated"); return .nil; end
      expanded = self~expandSetSubqueryPredicates(boundWhere)
      if expanded["error"] \== .nil then do; plan~failure = expanded["error"]; return .nil; end
    end
    predicate = .SQLPredicateParser~new~parse(expanded["text"])
    if predicate == .nil then do; plan~failure = self~sqlParseFailure("Invalid UPDATE WHERE predicate"); return .nil; end
    if \self~normalizeSinglePredicate(predicate, relation) then do; plan~failure = self~sqlParseFailure("Unknown UPDATE WHERE column"); return .nil; end
    if predicate~evaluate(row, relation) \== .true then return .nil
  end
  values = .table~new
  do spec over plan~assignments
    if \spec["computed"] then do; values[spec["column"]] = spec["literal"]; iterate; end
    evaluated = self~evaluateProjectionExpression(spec["expression"], row, relation)
    if \evaluated["ok"] then do; plan~failure = self~sqlUnsupported("UPDATE assignment expression is not implemented: " || spec["expression"]); return .nil; end
    values[spec["column"]] = evaluated["value"]
  end
  tooLong = self~fitValues(plan~definition, values)
  if tooLong \== .nil then do; plan~failure = tooLong; return .nil; end
  return values

/* Rows of a table without a primary key get the values that were computed for them (dev14).
   Rows that hold the same get the same, in one step.  The order matters: when the new content of one row is the old
   content of another row that still waits, that other row goes first, or it would be changed twice.  Rows that take
   each other's content in a circle cannot be told apart without a key: that is refused, before anything is changed. */
::method updateUnkeyedRows private
  use arg tableName, t, unkeyed
  definition = t~definition
  names = .array~new
  do name over definition~columnNames
    names~append(definition~canonicalColumn(name))
  end
  groups = .table~new
  order = .array~new
  do item over unkeyed
    row = item[1]; values = item[2]
    sig = self~exactRowSignature(row, names)
    if groups~hasIndex(sig) then iterate
    after = .table~new
    do name over names
      after[name] = row[name]
    end
    do key over values
      c = definition~canonicalColumn(key)
      if c == .nil then return self~sqlFailure("Unknown column: " || key)
      after[c] = self~coercedOrAsGiven(definition~column(c), values[key])
    end
    entry = .table~new
    entry["row"] = row; entry["values"] = values; entry["after"] = self~exactRowSignature(after, names)
    groups[sig] = entry
    order~append(sig)
  end
  waiting = .set~new
  do sig over order
    waiting~put(sig)
  end
  sequence = .array~new
  do while waiting~items > 0
    progressed = .false
    do sig over order
      if \waiting~hasIndex(sig) then iterate
      target = groups[sig]["after"]
      if target \== sig then if waiting~hasIndex(target) then iterate
      sequence~append(sig)
      waiting~remove(sig)
      progressed = .true
    end
    if \progressed then return self~sqlUnsupported("UPDATE that moves values between rows in a circle requires a primary key")
  end
  affected = 0
  do sig over sequence
    row = groups[sig]["row"]
    wanted = .table~new
    nulls = .array~new
    do name over names
      if row[name] == .nil then nulls~append(name)
      else wanted[name] = sqlExactText(row[name])
    end
    predicate = .SQLExactRowPredicate~new(wanted)
    predicate~nulls = nulls
    one = self~engine~updateWhere(tableName, predicate, groups[sig]["values"])
    if one~status \= .Error~SUCCESS then return one
    affected += one~affectedRows
  end
  rs = .DatabaseResult~new(.DatabaseOperationType~UPDATE)
  rs~affectedRows = affected
  return rs

::method exactRowSignature private
  use arg row, names
  out = .mutableBuffer~new
  do name over names
    v = sqlExactText(row[name])
    if v == .nil then out~append("N;")
    else out~append("V" || v~length || ":" || v)
  end
  return out~string

::method coercedOrAsGiven private            /* as the table will keep it, where the column can say so */
  use arg column, value
  if column == .nil then return value
  signal on syntax name asGiven
  return column~coerce(value)
asGiven:
  return value

/* The values that go into columns with a length, as the column keeps them (dev15): see DatabaseColumn~fitted.
   -> .nil when all fit, or the failure.  Only where enforceLengths is set. */
::method fitValues private
  use arg definition, values
  if self~enforceLengths \== .true then return .nil
  signal on syntax name tooLong
  do key over values~allIndexes
    c = definition~canonicalColumn(key)
    if c == .nil then iterate
    column = definition~column(c)
    if column == .nil then iterate
    if \column~hasMethod("FITTED") then iterate
    values[key] = column~fitted(values[key])
  end
  return .nil
tooLong:
  co = condition("O")
  messageText = co["ADDITIONAL"]
  if messageText \== .nil then if messageText~isA(.Array) then if messageText~items > 0 then messageText = messageText[1]
  if messageText == .nil then messageText = co["MESSAGE"]
  rs = .DatabaseResult~new
  return rs~fail(.Error~CONSTRAINT, messageText~string)

/* Is this value of an INSERT or of SET computed, or is it written out (dev14)?
   Written out: a quoted text, a number, NULL, TRUE, FALSE, DEFAULT, a parameter marker, and a word that is no column
   (kept as its characters, as before).  Computed: texts joined with ||, arithmetic, a subquery, a function call,
   and in UPDATE the name of a column. */
::method isComputedValue private
  use arg candidate, definition
  c = candidate~strip
  if c = "" then return .false
  u = c~translate
  if u = "NULL" | u = "TRUE" | u = "FALSE" | u = "DEFAULT" | c = "?" then return .false
  if datatype(c, "N") then return .false
  if self~isOneQuotedText(c) then return .false
  if c~left(1) == "(" then if self~matchingParen(c, 1) = c~length then return .true      /* dev20: (C), ((C + 1)) */
  if self~findTopLevelOperator(c, "||") > 0 then return .true
  if self~findTopLevelArithmetic(c, "*") > 0 | self~findTopLevelArithmetic(c, "+") > 0 | ,
     self~findTopLevelArithmetic(c, "-") > 0 | self~findTopLevelArithmetic(c, "/") > 0 then return .true
  if self~findScalarSubqueryOpen(c) > 0 then return .true
  open = c~pos("(")
  if open > 1 then do
    name = c~left(open - 1)~strip
    if name \= "" & verify(name~translate, "ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789_.$#@") = 0 then do
      if self~matchingParen(c, open) = c~length then return .true
    end
  end
  if definition \== .nil then do
    if verify(u, "ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789_.$#@") = 0 then do
      bare = c
      if bare~lastPos(".") > 0 then bare = bare~substr(bare~lastPos(".") + 1)
      if definition~canonicalColumn(bare) \== .nil then return .true
    end
  end
  return .false

::method isOneQuotedText private             /* 'it''s' is one text; 'a' || 'b' is not */
  use arg c
  q = c~left(1)
  if q \= "'" & q \= '"' then return .false
  i = 2
  do while i <= c~length
    if c~substr(i, 1) = q then do
      if i < c~length then do
        if c~substr(i + 1, 1) = q then do; i += 2; iterate; end
        return .false
      end
      return .true
    end
    i += 1
  end
  return .false

::method executeDeleteUsing private
  use arg targetText, usingText, whereText

  targetRef = self~parseTableRef(targetText)
  if targetRef == .nil then return self~sqlParseFailure("Invalid DELETE target table reference")
  sourceRef = self~parseTableRef(usingText)
  if sourceRef == .nil then return self~sqlParseFailure("Invalid DELETE USING table reference")

  targetObj = self~engine~table(targetRef["table"])
  if targetObj == .nil then return self~sqlFailure("Table not found: " || targetRef["table"])
  sourceObj = self~engine~table(sourceRef["table"])
  if sourceObj == .nil then return self~sqlFailure("Table not found: " || sourceRef["table"])

  entries = .array~new
  targetEntry = .table~new
  targetEntry["table"] = targetObj
  targetEntry["definition"] = targetObj~definition
  targetEntry["alias"] = targetRef["alias"]
  sourceEntry = .table~new
  sourceEntry["table"] = sourceObj
  sourceEntry["definition"] = sourceObj~definition
  sourceEntry["alias"] = sourceRef["alias"]
  entries~append(targetEntry)
  entries~append(sourceEntry)
  relation = .SQLAliasRelationDefinition~new(entries)

  predicate = .nil
  if whereText \= "" then do
    predicate = .SQLPredicateParser~new~parse(whereText)
    if predicate == .nil then return self~sqlParseFailure("Invalid DELETE USING WHERE predicate")
  end

  if targetObj~definition~primaryKey~items = 0 then return self~sqlUnsupported("DELETE USING requires a primary key on the target table")

  targetRows = targetObj~readRows
  sourceRows = sourceObj~readRows
  deleteKeys = .table~new

  do targetRaw over targetRows
    targetQualified = self~qualifiedAliasRow(targetEntry, targetRaw)
    matchedTarget = .false

    do sourceRaw over sourceRows
      values = targetQualified~values~copy
      do col over sourceObj~definition~columns
        values[sourceRef["alias"] || "." || col~name] = sourceRaw[col~name]
      end
      combined = .DatabaseRow~new(values)

      matched = .true
      if predicate \== .nil then matched = (predicate~evaluate(combined, relation) == .true)
      if matched then do
        matchedTarget = .true
        leave
      end
    end

    if matchedTarget then do
      sig = ""
      first = .true
      do pkName over targetObj~definition~primaryKey
        if \first then sig ||= "1F"x
        v = targetRaw[pkName]
        if v == .nil then v = ""
        sig ||= v~string
        first = .false
      end
      deleteKeys[sig] = targetRaw
    end
  end

  affected = 0
  do sig over deleteKeys~allIndexes
    targetRaw = deleteKeys[sig]
    pkPredicate = .nil
    do pkName over targetObj~definition~primaryKey
      piece = .SQLComparisonPredicate~new(pkName, "=", targetRaw[pkName])
      if pkPredicate == .nil then pkPredicate = piece
      else pkPredicate = .SQLLogicalPredicate~new("AND", pkPredicate, piece)
    end
    one = self~engine~deleteWhere(targetRef["table"], pkPredicate)
    if one~status \= .Error~SUCCESS then return one
    affected += one~affectedRows
  end

  rs = .DatabaseResult~new(.DatabaseOperationType~DELETE)
  rs~affectedRows = affected
  rs~accessPath = "DELETE_USING_NESTED_LOOP"
  return rs

::method executeDelete private
  use arg text
  rest = text~substr(13)~strip

  wherePos = self~findTopLevelKeyword(" " || rest, " WHERE ")
  if wherePos > 0 then do
    wherePos -= 1
    beforeWhere = rest~left(wherePos - 1)~strip
    predicateText = rest~substr(wherePos + 7)~strip
    if predicateText = "" then return self~sqlParseFailure("WHERE requires a predicate")
  end
  else do
    beforeWhere = rest
    predicateText = ""
  end

  usingPos = self~findTopLevelKeyword(" " || beforeWhere, " USING ")
  if usingPos > 0 then do
    usingPos -= 1
    targetText = beforeWhere~left(usingPos - 1)~strip
    usingText = beforeWhere~substr(usingPos + 7)~strip
    if targetText = "" then return self~sqlParseFailure("DELETE FROM requires a target table")
    if usingText = "" then return self~sqlParseFailure("DELETE USING requires a source table")
    return self~executeDeleteUsing(targetText, usingText, predicateText)
  end

  tableName = beforeWhere
  changed = self~changeGeneral(text, "DELETE", tableName, "", predicateText)      /* dev22 */
  if changed \== .nil then return changed
  if predicateText = "" then return self~engine~deleteWhere(tableName, .nil)

  -- Resolve IN/NOT IN/quantified set subqueries first.  A scalar correlated
  -- subquery may remain afterward and is then evaluated once per source row.
  expanded = self~expandSetSubqueryPredicates(predicateText)
  if expanded["error"] == .nil then predicateText = expanded["text"]

  if expanded["error"] \== .nil | self~findScalarSubqueryOpen(predicateText) > 0 then do
    t = self~engine~table(tableName)
    if t == .nil then return self~sqlFailure("Table not found: " || tableName)
    relation = .SQLRelationDefinition~new(t~definition, tableName)
    rows = t~readRows
    affected = 0
    do row over rows
      bound = self~bindScalarSubqueries(predicateText, row, relation)
      if bound == .nil then return self~sqlUnsupported("Correlated scalar subquery in DELETE could not be evaluated")
      boundExpanded = self~expandSetSubqueryPredicates(bound)
      if boundExpanded["error"] \== .nil then return boundExpanded["error"]
      pred = .SQLPredicateParser~new~parse(boundExpanded["text"])
      if pred == .nil then return self~sqlParseFailure("Invalid DELETE predicate")
      if \self~normalizeSinglePredicate(pred, relation) then return self~sqlParseFailure("Unknown DELETE WHERE column")
      if pred~evaluate(row, relation) \== .true then iterate
      pkPredicate = .nil
      do pkName over t~definition~primaryKey
        piece = .SQLComparisonPredicate~new(pkName, "=", row[pkName])
        if pkPredicate == .nil then pkPredicate = piece
        else pkPredicate = .SQLLogicalPredicate~new("AND", pkPredicate, piece)
      end
      if pkPredicate == .nil then return self~sqlUnsupported("Correlated DELETE requires a primary key")
      one = self~engine~deleteWhere(tableName, pkPredicate)
      if one~status \= .Error~SUCCESS then return one
      affected += one~affectedRows
    end
    rs = .DatabaseResult~new(.DatabaseOperationType~DELETE)
    rs~affectedRows = affected
    return rs
  end

  predicate = .SQLPredicateParser~new~parse(predicateText)
  if predicate == .nil then return self~sqlParseFailure("Invalid DELETE predicate")
  /* dev8: qualified references (T.N IN (...)) resolve as in SELECT */
  delTable = self~engine~table(tableName)
  if delTable \== .nil then self~normalizeSinglePredicate(predicate, .SQLRelationDefinition~new(delTable~definition, tableName))
  return self~engine~deleteWhere(tableName, predicate)

::method parseEquals private
  use arg text
  eq = text~pos("=")
  if eq = 0 then return .nil
  left = text~left(eq - 1)~strip
  right = text~substr(eq + 1)~strip
  if left = "" then return .nil
  if right = "" then return .nil
  out = .array~new
  out[1] = left
  out[2] = self~unquote(right)
  return out

::method splitList private
  use arg text
  out = .array~new
  current = .MutableBuffer~new
  quote = ""
  depth = 0
  i = 1
  do while i <= text~length
    ch = text~substr(i, 1)
    if quote \= "" then do
      current~append(ch)
      if ch = quote then do
        doubled = .false
        if i < text~length then do
          if text~substr(i + 1, 1) = quote then doubled = .true
        end
        if doubled then do
          current~append(quote)
          i += 1
        end
        else quote = ""
      end
    end
    else if ch = "'" then do
      quote = ch
      current~append(ch)
    end
    else if ch = '"' then do
      quote = ch
      current~append(ch)
    end
    else if ch = "(" then do
      depth += 1
      current~append(ch)
    end
    else if ch = ")" then do
      depth -= 1
      current~append(ch)
    end
    else if ch = "," then do
      if depth = 0 then do
        out~append(current~string~strip)
        current = .MutableBuffer~new
      end
      else current~append(ch)
    end
    else current~append(ch)
    i += 1
  end
  if current~string~strip \= "" then out~append(current~string~strip)
  return out

::method isSQLWhitespace private
  use arg ch
  if ch = " " then return .true
  if ch = x2c("09") then return .true
  if ch = x2c("0A") then return .true
  if ch = x2c("0D") then return .true
  return .false

::method skipSQLWhitespace private
  use arg text, pos
  do while pos <= text~length
    if \self~isSQLWhitespace(text~substr(pos, 1)) then leave
    pos += 1
  end
  return pos

::method trimmedList private
  use arg text
  out = .array~new
  do item over self~splitList(text)
    out~append(item~strip)
  end
  return out

::method matchingParen private
  use arg text, openPos
  depth = 0
  quote = ""
  i = openPos
  do while i <= text~length
    ch = text~substr(i, 1)
    if quote \= "" then do
      if ch = quote then do
        doubled = .false
        if i < text~length then do
          if text~substr(i + 1, 1) = quote then doubled = .true
        end
        if doubled then i += 1
        else quote = ""
      end
    end
    else if ch = "'" then quote = ch
    else if ch = '"' then quote = ch
    else if ch = "(" then depth += 1
    else if ch = ")" then do
      depth -= 1
      if depth = 0 then return i
    end
    i += 1
  end
  return 0

::method literal private
  use arg value
  value = value~strip
  if value~translate = "NULL" then return .nil
  return self~unquote(value)

::method unquote private
  use arg value
  value = value~strip
  if value~length >= 2 then do
    first = value~left(1)
    last = value~right(1)
    quoted = .false
    if first = "'" then do
      if last = "'" then quoted = .true
    end
    if first = '"' then do
      if last = '"' then quoted = .true
    end
    if quoted then do
      inner = value~substr(2, value~length - 2)
      return inner~changeStr(first || first, first)
    end
  end
  return value

::method unsupportedSelectReason private
  use arg text
  u = " " || text~translate || " "
  topFrom = self~findTopLevelKeyword(text, " FROM ")
  fromPos = u~pos(" FROM ")
  if fromPos > 0 then do
    tail = u~substr(fromPos + 6)
    stop = tail~length + 1
    p = tail~pos(" WHERE ")
    if p > 0 then stop = p
    p = tail~pos(" JOIN ")
    if p > 0 then do
      if p < stop then stop = p
    end
    fromRef = tail~left(stop - 1)
  end
  return ""

::method sqlFailure private
  use arg message
  return self~sqlParseFailure(message)

::method sqlParseFailure private
  use arg message
  rs = .DatabaseResult~new
  return rs~fail(.Error~SQLPARSEERROR, message)

::method sqlUnsupported private
  use arg message
  rs = .DatabaseResult~new
  return rs~fail(.Error~SQLUNSUPPORTED, message)


/* -------------------------------------------------------------------------
   Shared database abstraction interoperability surfaces (v0.14)
   ------------------------------------------------------------------------- */

::class DatabaseType public
::constant NULL      "NULL"
::constant BOOLEAN   "BOOLEAN"
::constant INTEGER   "INTEGER"
::constant DECIMAL   "DECIMAL"
::constant VARCHAR   "VARCHAR"
::constant DATE      "DATE"
::constant DATETIME  "DATETIME"
::constant BLOB      "BLOB"
::constant GEOMETRY  "GEOMETRY"
::constant UNKNOWN   "UNKNOWN"

::class DatabaseSpatialEncoding public
::constant OPAQUE       "OPAQUE"
::constant WKT          "WKT"
::constant WKBHEX       "WKBHEX"
::constant EWKBHEX      "EWKBHEX"
::constant GPKGBLOBHEX  "GPKGBLOBHEX"

::class DatabaseGeometryValue public subclass DatabaseValue
::attribute geometryType
::attribute srid
::attribute encoding

::method init
  use arg raw = "", geometryType = "", srid = 0, encoding = .nil, value = .nil
  if encoding == .nil then encoding = .DatabaseSpatialEncoding~OPAQUE
  if value == .nil then value = raw
  self~init:super(raw, value, .DatabaseType~GEOMETRY)
  self~geometryType = geometryType
  self~srid = srid
  self~encoding = encoding

::method string
  type = self~geometryType
  if type = "" then type = .DatabaseType~GEOMETRY
  return type || "(SRID=" || self~srid || "," || self~encoding || "=" || self~rawValue~string~left(24) || "...)"

::class DatabaseValue public
::attribute rawValue
::attribute value
::attribute typeName
::attribute null

::method init
  use arg rawValue = .nil, value = .nil, typeName = "UNKNOWN"
  self~rawValue = rawValue
  self~value = value
  self~typeName = typeName~string~translate
  self~null = (value == .nil)

::method nullValue class
  return self~new(.nil, .nil, .DatabaseType~NULL)

::method boolean class
  use arg value
  if value == .nil then return self~nullValue
  u = value~string~strip~translate
  if u = "TRUE" | u = "1" then return self~new(value, "TRUE", .DatabaseType~BOOLEAN)
  if u = "FALSE" | u = "0" then return self~new(value, "FALSE", .DatabaseType~BOOLEAN)
  return self~invalid(value, .DatabaseType~BOOLEAN)

::method integer class
  use arg value
  if value == .nil then return self~nullValue
  if \.NoSQLIntegerSupport~isInteger(value~string) then return self~invalid(value, .DatabaseType~INTEGER)
  return self~new(value, value~string, .DatabaseType~INTEGER)

::method decimal class
  use arg value
  if value == .nil then return self~nullValue
  if \datatype(value~string, "N") then return self~invalid(value, .DatabaseType~DECIMAL)
  return self~new(value, value~string, .DatabaseType~DECIMAL)

::method varchar class
  use arg value
  if value == .nil then return self~nullValue
  return self~new(value, value~string, .DatabaseType~VARCHAR)

::method date class
  use arg value
  if value == .nil then return self~nullValue
  return self~new(value, value~string, .DatabaseType~DATE)

::method datetime class
  use arg value
  if value == .nil then return self~nullValue
  return self~new(value, value~string, .DatabaseType~DATETIME)

::method blob class
  use arg value
  if value == .nil then return self~nullValue
  return self~new(value, value~string, .DatabaseType~BLOB)

::method geometry class
  use arg value, geometryType = "", srid = 0, encoding = .nil
  if value == .nil then return self~nullValue
  raw = value
  if value~hasMethod("hex") then raw = value~hex
  return .DatabaseGeometryValue~new(raw, geometryType, srid, encoding, value)

::method unknown class
  use arg value
  if value == .nil then return self~nullValue
  return self~new(value, value, .DatabaseType~UNKNOWN)

::method invalid class private
  use arg raw, typeName
  v = self~new(raw, raw, typeName)
  v~typeName = "INVALID:" || typeName
  return v

::class DatabaseColumnMetadata public
::attribute name
::attribute nativeType
::attribute commonType
::attribute nullable
::attribute ordinalPosition
::attribute geometryType
::attribute srid
::attribute textMode

::method init
  use arg name, nativeType, commonType, nullable, ordinalPosition, geometryType = "", srid = 0, textMode = "CLASSIC"
  self~name = name
  self~nativeType = nativeType
  self~commonType = commonType
  self~nullable = nullable
  self~ordinalPosition = ordinalPosition
  self~geometryType = geometryType
  self~srid = srid
  self~textMode = textMode

::class DatabaseTableMetadata public
::attribute name
::attribute columns

::method init
  use arg definition, geometryColumn = "", geometryType = "", srid = 0
  self~name = definition~name
  cols = .array~new
  ordinal = 1
  do col over definition~columns
    columnGeometryType = ""
    columnSrid = 0
    if geometryColumn \= "" then do
      if col~name~caselessEquals(geometryColumn) then do
        columnGeometryType = geometryType
        columnSrid = srid
      end
    end
    cols~append(.DatabaseColumnMetadata~new(col~name, col~type, self~commonType(col~type), col~nullable, ordinal, columnGeometryType, columnSrid, col~textMode))
    ordinal += 1
  end
  self~columns = cols

::method commonType private
  use arg nativeType
  t = nativeType~string~translate
  select
    when t = "BOOLEAN" then return .DatabaseType~BOOLEAN
    when t = "INTEGER" then return .DatabaseType~INTEGER
    when t = "DECIMAL" then return .DatabaseType~DECIMAL
    when t = "VARCHAR" then return .DatabaseType~VARCHAR
    when t = "TEXT" then return .DatabaseType~VARCHAR
    when t = "DATE" then return .DatabaseType~DATE
    when t = "DATETIME" then return .DatabaseType~DATETIME
    when t = "BLOB" then return .DatabaseType~BLOB
    when t = "GEOMETRY" then return .DatabaseType~GEOMETRY
    otherwise return .DatabaseType~UNKNOWN
  end

::class DatabaseDeferredQueryResult subclass DatabaseResult public
::attribute complete

::method init
  self~init:super(.DatabaseOperationType~QUERY)
  self~status = .Error~NOTEXECUTED
  self~error = .Error~SUCCESS
  self~message = "DEFERRED"
  self~complete = .false

::method completeFrom
  use arg source
  self~status = source~status
  self~error = source~error
  self~message = source~message
  self~operationType = source~operationType
  self~rows = source~rows
  self~affectedRows = source~affectedRows
  self~accessPath = source~accessPath
  self~rowsScanned = source~rowsScanned
  self~snapshotGeneration = source~snapshotGeneration
  self~indexedThrough = source~indexedThrough
  self~leftIndexedThrough = source~leftIndexedThrough
  self~rightIndexedThrough = source~rightIndexedThrough
  self~metadata = source~metadata
  self~complete = .true
  return self

::method rollbackFailure
  use arg errorCode = .nil, message = "Transaction did not commit"
  if errorCode == .nil then errorCode = .Error~TRANSACTIONFAILED
  self~status = .Error~ROLLEDBACK
  self~error = errorCode
  self~message = message
  self~rows = .array~new
  self~affectedRows = 0
  self~complete = .true
  return self

::method discard
  use arg errorCode = .nil, message = "Transaction discarded before commit"
  if errorCode == .nil then errorCode = .Error~SUCCESS
  self~status = .Error~NOTEXECUTED
  self~error = errorCode
  self~message = message
  self~rows = .array~new
  self~affectedRows = 0
  self~complete = .true
  return self

::class DatabaseSavepoint public
::attribute name
::attribute operationCount
::attribute transactionToken

::method init
  use arg name, operationCount, transactionToken
  self~name = name
  self~operationCount = operationCount
  self~transactionToken = transactionToken

::class DatabasePreparedStatement public
::attribute name
::attribute sql
::attribute parameterCount
::attribute transactionToken
::attribute status
::attribute error

::method init
  use arg name, sql, parameterCount, transactionToken, status = .nil, error = .nil
  if status == .nil then status = .Error~SUCCESS
  if error == .nil then error = .Error~SUCCESS
  self~name = name
  self~sql = sql
  self~parameterCount = parameterCount
  self~transactionToken = transactionToken
  self~status = status
  self~error = error

::class DatabasePreparedBatch public
::attribute statement
::attribute parameterSets
::attribute transactionToken

::method init
  use arg statement, transactionToken
  self~statement = statement
  self~transactionToken = transactionToken
  self~parameterSets = .array~new

::method add
  use arg parameters
  self~parameterSets~append(parameters)
  return self

::class DatabaseMovedValues
::method init
  expose column moved
  use strict arg column, moved
::method valuesFor
  expose column moved
  use strict arg row
  v = row[column~name]; if v == .nil then return .nil
  do m over moved; if column~compare(v, "=", m[1]) then do; t = .table~new; t[column~name] = m[2]; return t; end; end; return .nil
::class DatabaseMutationGraph public
::attribute engine
::attribute stageEngine
::attribute stageRoot
::attribute baseSignature
::attribute token
::attribute state
::attribute message
::attribute activeKeys
::attribute operationCount

::method init
  use arg engine
  self~engine = engine
  self~token = .DateTime~new~string || "-graph-" || random(100000,999999)
  self~state = "OPEN"
  self~message = ""
  self~activeKeys = .table~new
  self~operationCount = 0
  clone = .DatabaseFileSystem~stableClone(engine~root, self~token)
  if clone == .nil then do
    self~state = "FAILED"
    self~message = "Unable to create staged mutation graph"
    self~stageRoot = ""
    self~baseSignature = ""
    self~stageEngine = .nil
    return
  end
  self~stageRoot = clone["path"]
  self~baseSignature = clone["signature"]
  self~stageEngine = .FileDatabaseEngine~new(self~stageRoot, self)

::method eventRegistry
  return self~engine~events

::method execute
  use arg sqlText
  if self~state \= "OPEN" then return self~failure(.DatabaseOperationType~OPERATION, self~message)
  rs = .NoSQLServerSQL~new(self~stageEngine)~execute(sqlText)
  self~operationCount += 1
  if rs~status \= .Error~SUCCESS then do
    self~state = "FAILED"
    self~message = rs~message
  end
  return rs

::method stageDeleteWhereEquals
  use arg tableName, column, wanted
  key = "DELETE|" || tableName~translate || "|" || column~translate || "|" || self~keyValue(wanted)
  if \self~enter(key) then return self~failure(.DatabaseOperationType~DELETE, self~message)
  rs = self~stageEngine~deleteWhereEquals(tableName, column, wanted)
  self~operationCount += 1
  self~leave(key)
  if rs~status \= .Error~SUCCESS then do
    self~state = "FAILED"
    self~message = rs~message
  end
  return rs

::method stageSetNullWhereEquals
  use arg tableName, column, wanted
  key = "SETNULL|" || tableName~translate || "|" || column~translate || "|" || self~keyValue(wanted)
  if \self~enter(key) then return self~failure(.DatabaseOperationType~UPDATE, self~message)
  assignments = .table~new
  assignments[column] = .nil
  rs = self~stageEngine~updateWhereEquals(tableName, column, wanted, assignments)
  self~operationCount += 1
  self~leave(key)
  if rs~status \= .Error~SUCCESS then do
    self~state = "FAILED"
    self~message = rs~message
  end
  return rs

::method stageMoved                          /* moved: .Array of .Array(old value, new value) */
  use strict arg tableName, column, moved
  if \self~enter("MOVED|" || tableName~upper || "|" || column~upper) then return
  rs = self~stageEngine~updateMoved(tableName, column, moved); self~operationCount += 1; self~leave("MOVED|" || tableName~upper || "|" || column~upper); if rs~status \= .Error~SUCCESS then do; self~state = "FAILED"; self~message = rs~message; end
::method stageUpdateWhereEquals
  use arg tableName, whereColumn, wanted, setColumn, newValue
  key = "UPDATE|" || tableName~translate || "|" || whereColumn~translate || "|" || self~keyValue(wanted) || "|" || setColumn~translate || "|" || self~keyValue(newValue)
  if \self~enter(key) then return self~failure(.DatabaseOperationType~UPDATE, self~message)
  assignments = .table~new
  assignments[setColumn] = newValue
  rs = self~stageEngine~updateWhereEquals(tableName, whereColumn, wanted, assignments)
  self~operationCount += 1
  self~leave(key)
  if rs~status \= .Error~SUCCESS then do
    self~state = "FAILED"
    self~message = rs~message
  end
  return rs

::method deleteWhereAndCommit
  use arg tableName, predicate
  if self~state \= "OPEN" then return self~failure(.DatabaseOperationType~DELETE, self~message)
  rs = self~stageEngine~deleteWhere(tableName, predicate)
  self~operationCount += 1
  if rs~status \= .Error~SUCCESS then do
    self~state = "FAILED"
    self~message = rs~message
    self~rollback
    return rs
  end
  affected = rs~affectedRows
  commitResult = self~commit
  if commitResult~status \= .Error~COMMITTED then return rs~fail(commitResult~error, commitResult~message)
  rs~affectedRows = affected
  return rs

::method updateComputedAndCommit
  use strict arg tableName, computer
  if self~state \= "OPEN" then return self~failure(.DatabaseOperationType~UPDATE, self~message)
  rs = self~stageEngine~updateComputed(tableName, computer); self~operationCount += 1
  if rs~status \= .Error~SUCCESS then do; self~state = "FAILED"; self~message = rs~message; self~rollback; return rs; end
  affected = rs~affectedRows; done = self~commit; if done~status \= .Error~COMMITTED then return rs~fail(done~error, done~message); rs~affectedRows = affected; return rs
::method updateWhereAndCommit
  use arg tableName, predicate, assignments
  if self~state \= "OPEN" then return self~failure(.DatabaseOperationType~UPDATE, self~message)
  rs = self~stageEngine~updateWhere(tableName, predicate, assignments)
  self~operationCount += 1
  if rs~status \= .Error~SUCCESS then do
    self~state = "FAILED"
    self~message = rs~message
    self~rollback
    return rs
  end
  affected = rs~affectedRows
  commitResult = self~commit
  if commitResult~status \= .Error~COMMITTED then return rs~fail(commitResult~error, commitResult~message)
  rs~affectedRows = affected
  return rs

::method commit
  if self~state \= "OPEN" then return self~failure(.DatabaseOperationType~COMMIT, "Mutation graph is not open")
  if .DatabaseFileSystem~signature(self~engine~root) \= self~baseSignature then do
    self~message = "Database changed while mutation graph was staged"
    self~state = "FAILED"
    self~discardStage
    return self~failure(.DatabaseOperationType~COMMIT, self~message, .Error~TRANSACTIONFAILED)
  end

  before = .DatabaseEvent~new(.DatabaseEventType~BEFORE_COMMIT, "*", "MUTATION_GRAPH", .array~new, self~stageEngine, .true)
  self~eventRegistry~dispatch(before)
  if before~vetoed then do
    self~message = before~vetoMessage
    self~state = "FAILED"
    self~discardStage
    return self~failure(.DatabaseOperationType~COMMIT, self~message, .Error~CONSTRAINT)
  end

  if \self~engine~runtime~beginTransactionPublish(self~engine~root, self~token) then do
    self~message = "Another transaction or mutation graph is publishing"
    self~state = "FAILED"
    self~discardStage
    return self~failure(.DatabaseOperationType~COMMIT, self~message, .Error~TIMEOUT)
  end

  publishResult = .DatabaseFileSystem~publishClone(self~engine~root, self~stageRoot, self~baseSignature)
  self~engine~runtime~endTransactionPublish(self~engine~root, self~token)
  if publishResult \= 0 then do
    self~message = "Unable to publish staged mutation graph"
    self~state = "FAILED"
    return self~failure(.DatabaseOperationType~COMMIT, self~message, .Error~TRANSACTIONFAILED)
  end

  self~stageRoot = ""
  self~state = "COMMITTED"
  afterEngine = .FileDatabaseEngine~new(self~engine~root)
  after = .DatabaseEvent~new(.DatabaseEventType~AFTER_COMMIT, "*", "MUTATION_GRAPH", .array~new, afterEngine, .false)
  signal on syntax name afterCommitIgnored
  self~eventRegistry~dispatch(after)
  signal off syntax
  rs = .DatabaseResult~new(.DatabaseOperationType~COMMIT)
  rs~status = .Error~COMMITTED
  rs~error = .Error~SUCCESS
  rs~message = "COMMITTED"
  return rs
afterCommitIgnored:
  signal off syntax
  rs = .DatabaseResult~new(.DatabaseOperationType~COMMIT)
  rs~status = .Error~COMMITTED
  rs~error = .Error~SUCCESS
  rs~message = "COMMITTED"
  return rs

::method rollback
  if self~stageRoot \= "" then self~discardStage
  if self~state \= "COMMITTED" then self~state = "ROLLED_BACK"
  rs = .DatabaseResult~new(.DatabaseOperationType~ROLLBACK)
  rs~status = .Error~NOTEXECUTED
  rs~error = .Error~SUCCESS
  rs~message = "DISCARDED"
  return rs

::method enter private
  use arg key
  if self~activeKeys[key] \== .nil then do
    self~state = "FAILED"
    self~message = "Mutation graph cycle detected: " || key
    return .false
  end
  self~activeKeys[key] = .true
  return .true

::method leave private
  use arg key
  self~activeKeys~remove(key)
  return .true

::method keyValue private
  use arg value
  if value == .nil then return "<NULL>"
  return value~string

::method discardStage private
  if self~stageRoot \= "" then do
    .DatabaseFileSystem~removeTree(self~stageRoot)
    self~stageRoot = ""
  end

::method failure private
  use arg operationType, message, errorCode
  if arg(3, "O") then errorCode = .Error~TRANSACTIONFAILED
  rs = .DatabaseResult~new(operationType)
  return rs~fail(errorCode, message)

::class DatabaseTransaction subclass NoSQLAlchemyObject public
::attribute engine
::attribute state
::attribute token
::attribute operations
::attribute prepared
::attribute savepoints
::attribute stageRoot
::attribute baseSignature
::attribute initError
::attribute lastMutationResults

::method init
  use arg engine, alchemySealer = .nil, alchemyAuthority = .nil
  self~init:super("TRANSACTION", alchemySealer, alchemyAuthority)
  self~registerNoSQLMethod("EXECUTE", "queue SQL in a staged transaction", "MUTATE")
  self~registerNoSQLMethod("COMMIT", "commit the staged mutation graph", "MUTATE")
  self~registerNoSQLMethod("ROLLBACK", "discard staged transaction state", "MUTATE")
  self~engine = engine
  self~state = "OPEN"
  self~token = .DateTime~new~string || "-" || random(100000,999999)
  self~operations = .array~new
  self~prepared = .table~new
  self~savepoints = .table~new
  self~lastMutationResults = .array~new
  self~initError = .nil
  stage = .DatabaseFileSystem~stableClone(engine~root, self~token)
  if stage == .nil then do
    self~state = "FAILED"
    self~initError = .Error~TRANSACTIONFAILED
    self~stageRoot = ""
    self~baseSignature = ""
  end
  else do
    self~stageRoot = stage["path"]
    self~baseSignature = stage["signature"]
  end

::method execute
  use arg sqlText
  if self~state \= "OPEN" then return self~invalidState("Transaction is not open")
  op = .table~new
  op["kind"] = "EXECUTE"
  op["sql"] = sqlText
  self~operations~append(op)
  rs = .DatabaseResult~new(.DatabaseOperationType~EXECUTE)
  rs~status = .Error~NOTEXECUTED
  rs~error = .Error~SUCCESS
  rs~message = "QUEUED"
  return rs

::method query
  use arg sqlText
  if self~state \= "OPEN" then do
    ref = .DatabaseDeferredQueryResult~new
    ref~status = .Error~NOTEXECUTED
    ref~error = .Error~INVALIDSTATE
    ref~message = "Transaction is not open"
    return ref
  end
  ref = .DatabaseDeferredQueryResult~new
  op = .table~new
  op["kind"] = "QUERY"
  op["sql"] = sqlText
  op["deferred"] = ref
  self~operations~append(op)
  return ref

::method savepoint
  use arg name
  if self~state \= "OPEN" then return self~invalidState("Transaction is not open")
  key = name~string~translate
  if self~savepoints[key] \== .nil then do
    rs = .DatabaseResult~new(.DatabaseOperationType~SAVEPOINT)
    return rs~fail(.Error~INVALIDSAVEPOINT, "Duplicate savepoint: " || name)
  end
  sp = .DatabaseSavepoint~new(name~string, self~operations~items, self~token)
  self~savepoints[key] = sp
  return sp

::method rollbackTo
  use arg savepoint
  if self~state \= "OPEN" then return self~invalidState("Transaction is not open")
  if savepoint == .nil then return self~invalidSavepoint("Missing savepoint")
  if \savepoint~isA(.DatabaseSavepoint) then return self~invalidSavepoint("Invalid savepoint object")
  if savepoint~transactionToken \= self~token then return self~invalidSavepoint("Savepoint belongs to another transaction")
  stored = self~savepoints[savepoint~name~translate]
  if stored == .nil then return self~invalidSavepoint("Unknown savepoint: " || savepoint~name)
  keep = .array~new
  do i = 1 to savepoint~operationCount
    keep~append(self~operations[i])
  end
  do i = savepoint~operationCount + 1 to self~operations~items
    op = self~operations[i]
    ref = op["deferred"]
    if ref \== .nil then ref~discard(.Error~INVALIDSAVEPOINT, "Deferred query removed by rollback to savepoint")
  end
  self~operations = keep
  -- Savepoints created after the target are no longer valid.
  keys = self~savepoints~allIndexes
  do key over keys
    candidate = self~savepoints[key]
    if candidate~operationCount > savepoint~operationCount then self~savepoints~remove(key)
  end
  rs = .DatabaseResult~new(.DatabaseOperationType~ROLLBACKTOSAVEPOINT)
  rs~status = .Error~NOTEXECUTED
  rs~error = .Error~SUCCESS
  rs~message = "STAGED STATE REWOUND"
  return rs

::method prepareStatement
  use arg name, sqlText
  if self~state \= "OPEN" then return .DatabasePreparedStatement~new(name, sqlText, 0, self~token, .Error~NOTEXECUTED, .Error~INVALIDSTATE)
  key = name~string~translate
  if self~prepared[key] \== .nil then return .DatabasePreparedStatement~new(name, sqlText, 0, self~token, .Error~NOTEXECUTED, .Error~DUPLICATEPREPARED)
  count = .DatabaseParameterBinder~countPlaceholders(sqlText)
  ps = .DatabasePreparedStatement~new(name~string, sqlText~string, count, self~token)
  self~prepared[key] = ps
  return ps

::method executePrepared
  use arg statement, parameters
  if self~state \= "OPEN" then return self~invalidState("Transaction is not open")
  validation = self~validatePrepared(statement, parameters)
  if validation \== .nil then return validation
  op = .table~new
  op["kind"] = "PREPARED"
  op["statement"] = statement
  op["parameters"] = parameters
  self~operations~append(op)
  rs = .DatabaseResult~new(.DatabaseOperationType~PREPAREDEXECUTION)
  rs~status = .Error~NOTEXECUTED
  rs~error = .Error~SUCCESS
  rs~message = "QUEUED"
  return rs

::method prepareBatch
  use arg statement
  return .DatabasePreparedBatch~new(statement, self~token)

::method executePreparedBatch
  use arg batch
  if self~state \= "OPEN" then return self~invalidState("Transaction is not open")
  if batch == .nil then return self~prepareFailure(.Error~PREPAREFAILED, "Missing prepared batch")
  if \batch~isA(.DatabasePreparedBatch) then return self~prepareFailure(.Error~PREPAREFAILED, "Invalid prepared batch")
  if batch~transactionToken \= self~token then return self~prepareFailure(.Error~PREPAREFAILED, "Prepared batch belongs to another transaction")
  do parameters over batch~parameterSets
    validation = self~validatePrepared(batch~statement, parameters)
    if validation \== .nil then return validation
  end
  op = .table~new
  op["kind"] = "PREPARED_BATCH"
  op["batch"] = batch
  self~operations~append(op)
  rs = .DatabaseResult~new(.DatabaseOperationType~PREPAREDBATCH)
  rs~status = .Error~NOTEXECUTED
  rs~error = .Error~SUCCESS
  rs~message = "QUEUED"
  return rs

::method validatePrepared private
  use arg statement, parameters
  if statement == .nil then return self~prepareFailure(.Error~PREPAREFAILED, "Missing prepared statement")
  if \statement~isA(.DatabasePreparedStatement) then return self~prepareFailure(.Error~PREPAREFAILED, "Invalid prepared statement")
  if statement~transactionToken \= self~token then return self~prepareFailure(.Error~PREPAREFAILED, "Prepared statement belongs to another transaction")
  declared = self~prepared[statement~name~translate]
  if declared == .nil then return self~prepareFailure(.Error~PREPAREFAILED, "Prepared statement has not been declared")
  if statement~error \= .Error~SUCCESS then return self~prepareFailure(statement~error, "Prepared statement declaration failed")
  if parameters == .nil then count = 0
  else count = parameters~items
  if count \= statement~parameterCount then return self~prepareFailure(.Error~PARAMETERCOUNT, "Prepared parameter count mismatch")
  if parameters \== .nil then do parameter over parameters
    if parameter~isA(.DatabaseValue) then do
      if parameter~typeName~startsWith("INVALID:") then return self~prepareFailure(.Error~INVALIDPARAMETER, "Invalid prepared parameter")
    end
  end
  return .nil

::method commit
  self~lastMutationResults = .array~new
  if self~state \= "OPEN" then return self~invalidState("Transaction cannot be committed in state " || self~state)
  if self~initError \== .nil then do
    self~state = "FAILED"
    return self~prepareFailure(.Error~TRANSACTIONFAILED, "Unable to create transaction snapshot")
  end
  if .DatabaseFileSystem~signature(self~engine~root) \= self~baseSignature then do
    self~discardStage
    self~state = "FAILED"
    return self~prepareFailure(.Error~TRANSACTIONFAILED, "Database changed after transaction began")
  end

  stageEngine = .FileDatabaseEngine~new(self~stageRoot)
  stageSql = .NoSQLServerSQL~new(stageEngine)
  completedQueries = .array~new
  do op over self~operations
    kind = op["kind"]
    select
      when kind = "EXECUTE" then opResult = stageSql~execute(op["sql"])
      when kind = "QUERY" then opResult = stageSql~execute(op["sql"])
      when kind = "PREPARED" then do
        bound = .DatabaseParameterBinder~bind(op["statement"], op["parameters"])
        if bound~isA(.DatabaseResult) then opResult = bound
        else opResult = stageSql~execute(bound)
      end
      when kind = "PREPARED_BATCH" then do
        opResult = .DatabaseResult~new(.DatabaseOperationType~PREPAREDBATCH)
        do parameters over op["batch"]~parameterSets
          bound = .DatabaseParameterBinder~bind(op["batch"]~statement, parameters)
          if bound~isA(.DatabaseResult) then do
            opResult = bound
            leave
          end
          oneResult = stageSql~execute(bound)
          if oneResult~status \= .Error~SUCCESS then do
            opResult = oneResult
            leave
          end
          if self~isMutationOperation(oneResult~operationType) then self~lastMutationResults~append(oneResult)
          opResult~affectedRows += oneResult~affectedRows
        end
      end
      otherwise opResult = self~prepareFailure(.Error~INVALIDOPERATION, "Unknown transaction operation")
    end
    if opResult~status \= .Error~SUCCESS then do
      self~rollbackDeferred(.Error~TRANSACTIONFAILED, "Transaction operation failed: " || opResult~error)
      self~discardStage
      self~state = "FAILED"
      rs = .DatabaseResult~new(.DatabaseOperationType~COMMIT)
      rs~status = .Error~ROLLEDBACK
      rs~error = .Error~TRANSACTIONFAILED
      rs~message = opResult~message
      return rs
    end
    if kind \= "PREPARED_BATCH" then do
      if self~isMutationOperation(opResult~operationType) then self~lastMutationResults~append(opResult)
    end
    if kind = "QUERY" then do
      pair = .table~new
      pair["ref"] = op["deferred"]
      pair["result"] = opResult
      completedQueries~append(pair)
    end
  end

  if .DatabaseFileSystem~signature(self~engine~root) \= self~baseSignature then do
    self~rollbackDeferred(.Error~TRANSACTIONFAILED, "Database changed during transaction commit")
    self~discardStage
    self~state = "FAILED"
    rs = .DatabaseResult~new(.DatabaseOperationType~COMMIT)
    rs~status = .Error~ROLLEDBACK
    rs~error = .Error~TRANSACTIONFAILED
    rs~message = "Database changed during transaction commit"
    return rs
  end

  if \self~engine~runtime~beginTransactionPublish(self~engine~root, self~token) then do
    self~rollbackDeferred(.Error~TIMEOUT, "Another transaction is publishing")
    self~discardStage
    self~state = "FAILED"
    return self~prepareFailure(.Error~TIMEOUT, "Another transaction is publishing")
  end

  publishResult = .DatabaseFileSystem~publishClone(self~engine~root, self~stageRoot, self~baseSignature)
  self~engine~runtime~endTransactionPublish(self~engine~root, self~token)
  if publishResult \= 0 then do
    if publishResult = 10 then publishMessage = "Database changed during transaction publication"
    else publishMessage = "Unable to publish transaction"
    self~rollbackDeferred(.Error~TRANSACTIONFAILED, publishMessage)
    self~state = "FAILED"
    rs = .DatabaseResult~new(.DatabaseOperationType~COMMIT)
    rs~status = .Error~ROLLEDBACK
    rs~error = .Error~TRANSACTIONFAILED
    rs~message = publishMessage
    return rs
  end
  self~stageRoot = ""
  do pair over completedQueries
    pair["ref"]~completeFrom(pair["result"])
  end
  self~state = "COMMITTED"
  rs = .DatabaseResult~new(.DatabaseOperationType~COMMIT)
  rs~status = .Error~COMMITTED
  rs~error = .Error~SUCCESS
  rs~message = "COMMITTED"
  return rs

::method rollback
  if self~state \= "OPEN" then return self~invalidState("Transaction cannot be rolled back in state " || self~state)
  do op over self~operations
    ref = op["deferred"]
    if ref \== .nil then ref~discard(.Error~SUCCESS, "Transaction discarded before commit")
  end
  self~discardStage
  self~state = "ROLLED_BACK"
  rs = .DatabaseResult~new(.DatabaseOperationType~ROLLBACK)
  rs~status = .Error~NOTEXECUTED
  rs~error = .Error~SUCCESS
  rs~message = "DISCARDED"
  return rs

::method isMutationOperation private
  use arg operationType
  if operationType == .nil then return .false
  if operationType = .DatabaseOperationType~INSERT then return .true
  if operationType = .DatabaseOperationType~UPDATE then return .true
  if operationType = .DatabaseOperationType~DELETE then return .true
  return .false

::method rollbackDeferred private
  use arg errorCode, message
  do op over self~operations
    ref = op["deferred"]
    if ref \== .nil then ref~rollbackFailure(errorCode, message)
  end

::method discardStage private
  if self~stageRoot \= "" then do
    .DatabaseFileSystem~removeTree(self~stageRoot)
    self~stageRoot = ""
  end

::method invalidState private
  use arg message
  rs = .DatabaseResult~new(.DatabaseOperationType~OPERATION)
  return rs~fail(.Error~INVALIDSTATE, message)

::method invalidSavepoint private
  use arg message
  rs = .DatabaseResult~new(.DatabaseOperationType~ROLLBACKTOSAVEPOINT)
  return rs~fail(.Error~INVALIDSAVEPOINT, message)

::method prepareFailure private
  use arg code, message
  rs = .DatabaseResult~new(.DatabaseOperationType~PREPAREDSTATEMENT)
  return rs~fail(code, message)

::class DatabaseParameterBinder public
::method countPlaceholders class
  use arg sqlText
  count = 0
  quote = ""
  i = 1
  do while i <= sqlText~length
    ch = sqlText~substr(i,1)
    if quote \= "" then do
      if ch = quote then do
        if i < sqlText~length then do
          if sqlText~substr(i+1,1) = quote then do
            i += 2
            iterate
          end
        end
        quote = ""
      end
      i += 1
      iterate
    end
    if ch = "'" | ch = '"' then quote = ch
    else if ch = "?" then count += 1
    i += 1
  end
  return count

::method bind class
  use arg statement, parameters
  if parameters == .nil then parameters = .array~new
  if parameters~items \= statement~parameterCount then do
    rs = .DatabaseResult~new(.DatabaseOperationType~PREPAREDEXECUTION)
    return rs~fail(.Error~PARAMETERCOUNT, "Prepared parameter count mismatch")
  end
  out = ""
  quote = ""
  p = 1
  i = 1
  sqlText = statement~sql
  do while i <= sqlText~length
    ch = sqlText~substr(i,1)
    if quote \= "" then do
      out ||= ch
      if ch = quote then do
        if i < sqlText~length then do
          if sqlText~substr(i+1,1) = quote then do
            out ||= quote
            i += 2
            iterate
          end
        end
        quote = ""
      end
      i += 1
      iterate
    end
    if ch = "'" | ch = '"' then do
      quote = ch
      out ||= ch
    end
    else if ch = "?" then do
      rendered = self~render(parameters[p])
      if rendered~isA(.DatabaseResult) then return rendered
      out ||= rendered
      p += 1
    end
    else out ||= ch
    i += 1
  end
  return out

::method render class private
  use arg parameter
  if parameter == .nil then return "NULL"
  if parameter~isA(.DatabaseValue) then value = parameter
  else value = .DatabaseValue~unknown(parameter)
  if value~typeName~startsWith("INVALID:") then do
    rs = .DatabaseResult~new(.DatabaseOperationType~PREPAREDEXECUTION)
    return rs~fail(.Error~INVALIDPARAMETER, "Invalid prepared parameter")
  end
  if value~null then return "NULL"
  typeName = value~typeName~translate
  select
    when typeName = .DatabaseType~INTEGER then do
      if \.NoSQLIntegerSupport~isInteger(value~value~string) then return self~invalidParameter("Invalid INTEGER parameter")
      return value~value~string
    end
    when typeName = .DatabaseType~DECIMAL then do
      if \datatype(value~value~string, "N") then return self~invalidParameter("Invalid DECIMAL parameter")
      return value~value~string
    end
    when typeName = .DatabaseType~BOOLEAN then do
      u = value~value~string~translate
      if u = "TRUE" | u = "FALSE" then return u
      return self~invalidParameter("Invalid BOOLEAN parameter")
    end
    when typeName = .DatabaseType~VARCHAR then return self~quoteText(value~value)
    when typeName = .DatabaseType~DATE then return self~quoteText(value~value)
    when typeName = .DatabaseType~DATETIME then return self~quoteText(value~value)
    when typeName = .DatabaseType~BLOB then return self~quoteText(value~value)
    when typeName = .DatabaseType~UNKNOWN then return self~quoteText(value~value)
    otherwise return self~invalidParameter("Unsupported parameter type")
  end

::method quoteText class private
  use arg value
  return "'" || value~string~changeStr("'", "''") || "'"

::method invalidParameter class private
  use arg message
  rs = .DatabaseResult~new(.DatabaseOperationType~PREPAREDEXECUTION)
  return rs~fail(.Error~INVALIDPARAMETER, message)

::class DatabaseFileSystem public
::method canonicalRoot class
  use arg source
  source = source~string~strip
  do while source~right(1) = "/"
    source = source~left(source~length - 1)
  end
  call SysFileTree source || "/database.yaml", "anchor.", "FO"
  if anchor.0 \= 1 then return source
  marker = "/database.yaml"
  markerPos = anchor.1~lastpos(marker)
  if markerPos = 0 then return source
  return anchor.1~left(markerPos - 1)

::method signature class
  use arg source
  root = self~canonicalRoot(source)
  catalogPath = root || "/database.yaml"
  if stream(catalogPath, "c", "query exists") = "" then return "MISSING"
  raw = .Yaml~new~parseFile(catalogPath)
  sig = "format=" || raw["formatVersion"] || ";"
  names = raw["tables"]
  if names == .nil then return sig
  do name over names
    tablePath = root || "/tables/" || name || "/table.yaml"
    if stream(tablePath, "c", "query exists") = "" then do
      sig ||= name || ":MISSING;"
      iterate
    end
    t = .Yaml~new~parseFile(tablePath)
    generation = t["generation"]
    if generation == .nil then generation = 0
    rowCount = t["rowCount"]
    if rowCount == .nil then rowCount = "?"
    sig ||= name || ":" || generation || ":" || rowCount || ";"
  end
  return sig

::method stableClone class
  use arg source, token = "tx"
  root = self~canonicalRoot(source)
  do attempt = 1 to 8
    before = self~signature(root)
    target = SysTempFileName(root || ".txn-??????")
    if SysMkDir(target) \= 0 then return .nil
    if self~copyTree(root, target) \= 0 then do
      self~removeTree(target)
      return .nil
    end
    after = self~signature(root)
    cloneSig = self~signature(target)
    if before = after then do
      if cloneSig = before then do
        answer = .table~new
        answer["path"] = target
        answer["signature"] = before
        return answer
      end
    end
    self~removeTree(target)
  end
  return .nil

::method copyTree class
  use arg source, target
  call SysFileTree source || "/*", "dirs.", "DOS"
  do i = 1 to dirs.0
    relative = dirs.i~substr(source~length + 1)
    rc = SysMkDir(target || relative)
    if rc \= 0 then do
      if stream(target || relative, "c", "query exists") = "" then return rc
    end
  end
  call SysFileTree source || "/*", "files.", "FOS"
  do i = 1 to files.0
    relative = files.i~substr(source~length + 1)
    rc = SysFileCopy(files.i, target || relative)
    if rc \= 0 then return rc
  end
  return 0

::method removeTree class
  use arg target
  if target == .nil then return 0
  if target = "" then return 0
  call SysFileTree target || "/*", "files.", "FOS"
  do i = 1 to files.0
    call SysFileDelete files.i
  end
  call SysFileTree target || "/*", "dirs.", "DOS"
  do i = dirs.0 to 1 by -1
    call SysRmDir dirs.i
  end
  call SysRmDir target
  return 0

::method publicationJournalPath class
  use arg liveRoot
  root = self~canonicalRoot(liveRoot)
  return root || ".txpublish.yaml"

::method writePublicationIntent class private
  use arg liveRoot, stageRoot, backupRoot, expectedSignature
  journalPath = self~publicationJournalPath(liveRoot)
  tmp = stageRoot || "/txpublish.yaml.new"      /* dev23: in the copy that is thrown away when this process is killed here; beside the database it stayed for ever */
  raw = .table~new
  raw["formatVersion"] = 1
  raw["liveRoot"] = liveRoot
  raw["stageRoot"] = stageRoot
  raw["backupRoot"] = backupRoot
  raw["expectedSignature"] = expectedSignature
  raw["created"] = .DateTime~new~string
  .Yaml~toYamlFile(raw, tmp)
  moveRc = SysFileMove(tmp, journalPath)
  if moveRc \= 0 then do
    call SysFileDelete tmp
    return moveRc
  end
  return 0

::method recoverPublication class
  use arg source
  liveRoot = self~canonicalRoot(source)
  journalPath = liveRoot || ".txpublish.yaml"
  if stream(journalPath, "c", "query exists") = "" then return 0

  signal on syntax name recoveryBroken
  raw = .Yaml~new~parseFile(journalPath)
  stageRoot = raw["stageRoot"]
  backupRoot = raw["backupRoot"]
  expectedSignature = raw["expectedSignature"]
  if stageRoot == .nil | backupRoot == .nil | expectedSignature == .nil then signal recoveryBroken

  liveExists = (stream(liveRoot || "/database.yaml", "c", "query exists") \= "")
  stageExists = (stream(stageRoot || "/database.yaml", "c", "query exists") \= "")
  backupExists = (stream(backupRoot || "/database.yaml", "c", "query exists") \= "")

  -- Intent exists but live was never renamed.  Commit only if the live
  -- database still matches the transaction's original snapshot.
  if liveExists & stageExists & \backupExists then do
    if self~signature(liveRoot) \= expectedSignature then do
      self~removeTree(stageRoot)
      call SysFileDelete journalPath
      return 20
    end
    moveLive = SysFileMove(liveRoot, backupRoot)
    if moveLive \= 0 then return 21
    backupExists = .true
    liveExists = .false
  end

  -- The authoritative tree has been renamed away.  The backup must still
  -- be the exact snapshot we intended to replace before the stage may win.
  if \liveExists & backupExists & stageExists then do
    if self~signature(backupRoot) \= expectedSignature then do
      call SysFileMove backupRoot, liveRoot
      self~removeTree(stageRoot)
      call SysFileDelete journalPath
      return 22
    end
    moveStage = SysFileMove(stageRoot, liveRoot)
    if moveStage \= 0 then do
      call SysFileMove backupRoot, liveRoot
      return 23
    end
    liveExists = .true
    stageExists = .false
  end

  -- Stage already became live: publication is committed; only cleanup was
  -- interrupted.  A missing stage with only a backup means publication could
  -- not complete, so restore the old authoritative tree instead.
  if liveExists & backupExists & \stageExists then do
    self~removeTree(backupRoot)
    call SysFileDelete journalPath
    return 1
  end
  if \liveExists & backupExists & \stageExists then do
    restoreRc = SysFileMove(backupRoot, liveRoot)
    if restoreRc = 0 then call SysFileDelete journalPath
    return 2
  end

  -- A fully recovered/rolled-back state can leave only the journal behind.
  if liveExists & \backupExists & \stageExists then do
    call SysFileDelete journalPath
    return 3
  end

  -- If both live and stage exist after a failed publication rollback and the
  -- live signature is still the base snapshot, discard the unpublished stage.
  if liveExists & stageExists & \backupExists then do
    if self~signature(liveRoot) = expectedSignature then do
      self~removeTree(stageRoot)
      call SysFileDelete journalPath
      return 4
    end
  end
  return 24

recoveryBroken:
  return 25

::method publishClone class
  use arg liveRoot, stageRoot, expectedSignature
  liveRoot = self~canonicalRoot(liveRoot)
  recoveryRc = self~recoverPublication(liveRoot)
  journalPath = self~publicationJournalPath(liveRoot)
  if stream(journalPath, "c", "query exists") \= "" then return 13
  if self~signature(liveRoot) \= expectedSignature then return 10
  backup = SysTempFileName(liveRoot || ".backup-??????")
  -- SysTempFileName reserves a pathname.  Publication needs that pathname to
  -- be available for the directory rename.
  if stream(backup, "c", "query exists") \= "" then call SysFileDelete backup
  intentRc = self~writePublicationIntent(liveRoot, stageRoot, backup, expectedSignature)
  if intentRc \= 0 then return 14

  moveLive = SysFileMove(liveRoot, backup)
  if moveLive \= 0 then do
    call SysFileDelete journalPath
    return 11
  end
  if self~signature(backup) \= expectedSignature then do
    call SysFileMove backup, liveRoot
    call SysFileDelete journalPath
    return 15
  end

  moveStage = SysFileMove(stageRoot, liveRoot)
  if moveStage \= 0 then do
    call SysFileMove backup, liveRoot
    return 12
  end
  self~removeTree(backup)
  call SysFileDelete journalPath
  return 0

::class SQLDatabase subclass NoSQLServerSQL public


/* -------------------------------------------------------------------------
   database_core compatibility facade (v0.22 baseline, v0.34 extensions)

   These classes are deliberately namespaced.  Do not ::requires database_core
   alongside NoSQLServer.cls: both packages publish several same-named classes
   with different method semantics.  The facade maps observable contracts while
   retaining FileDatabaseEngine / DatabaseRow / DatabaseResult native behavior.
   v0.69 extends this facade with the v0.34 relational-source shape and spatial
   metadata/value fields without claiming binary class identity with DB Core.
   ------------------------------------------------------------------------- */

::class NoSQLDatabaseCoreIsolation public
::constant DEFAULT          "DEFAULT"
::constant READUNCOMMITTED  "READUNCOMMITTED"
::constant READCOMMITTED    "READCOMMITTED"
::constant REPEATABLEREAD   "REPEATABLEREAD"
::constant SERIALIZABLE     "SERIALIZABLE"

::class NoSQLDatabaseCoreAccessMode public
::constant DEFAULT    "DEFAULT"
::constant READONLY   "READONLY"
::constant READWRITE  "READWRITE"

::class NoSQLDatabaseCoreSpatialEncoding public
::constant OPAQUE       "OPAQUE"
::constant WKT          "WKT"
::constant WKBHEX       "WKBHEX"
::constant EWKBHEX      "EWKBHEX"
::constant GPKGBLOBHEX  "GPKGBLOBHEX"

::class NoSQLDatabaseCoreValue public
::attribute nativeValue
::attribute raw
::attribute rawValue
::attribute value
::attribute typeName
::attribute isNull
::attribute null
::attribute geometryType
::attribute srid
::attribute encoding

::method init
  use arg nativeValue
  self~nativeValue = nativeValue
  self~geometryType = ""
  self~srid = 0
  self~encoding = .NoSQLDatabaseCoreSpatialEncoding~OPAQUE
  if nativeValue == .nil then do
    self~raw = .nil
    self~rawValue = .nil
    self~value = .nil
    self~typeName = .DatabaseType~NULL
    self~isNull = .true
    self~null = .true
    return
  end
  self~raw = nativeValue~rawValue
  self~rawValue = nativeValue~rawValue
  self~value = nativeValue~value
  self~typeName = nativeValue~typeName
  if self~typeName = .DatabaseType~BOOLEAN then do
    u = nativeValue~value~string~translate
    if u = "TRUE" | u = "1" then self~value = .true
    else if u = "FALSE" | u = "0" then self~value = .false
  end
  if self~typeName = .DatabaseType~GEOMETRY then do
    if nativeValue~hasMethod("geometryType") then self~geometryType = nativeValue~geometryType
    if nativeValue~hasMethod("srid") then self~srid = nativeValue~srid
    if nativeValue~hasMethod("encoding") then self~encoding = nativeValue~encoding
    geometryObject = nativeValue~value
    if geometryObject \== .nil then do
      if geometryObject~hasMethod("geometryType") then self~geometryType = geometryObject~geometryType
      if geometryObject~hasMethod("srid") then self~srid = geometryObject~srid
      if geometryObject~hasMethod("hex") then do
        self~raw = geometryObject~hex
        self~rawValue = geometryObject~hex
        self~encoding = .NoSQLDatabaseCoreSpatialEncoding~GPKGBLOBHEX
      end
    end
  end
  self~isNull = nativeValue~null
  self~null = nativeValue~null

::method string
  if self~isNull then return "NULL"
  if self~typeName = .DatabaseType~GEOMETRY then do
    type = self~geometryType
    if type = "" then type = .DatabaseType~GEOMETRY
    return type || "(SRID=" || self~srid || "," || self~encoding || "=" || self~raw~string~left(24) || "...)"
  end
  if self~raw == .nil then return ""
  return self~raw~string

::class NoSQLDatabaseCoreGeometryValue public subclass NoSQLDatabaseCoreValue
::method init
  use arg nativeValue
  self~init:super(nativeValue)

::class NoSQLDatabaseCoreRow public
::attribute nativeRow
::attribute columnNames

::method init
  use arg nativeRow, columnNames = .nil
  self~nativeRow = nativeRow
  if columnNames == .nil then columnNames = .array~new
  self~columnNames = columnNames

::method at
  use arg name
  if self~nativeRow == .nil then return .nil
  nativeValue = self~nativeRow~valueAt(name)
  if nativeValue == .nil then return .nil
  if nativeValue~typeName = .DatabaseType~GEOMETRY then return .NoSQLDatabaseCoreGeometryValue~new(nativeValue)
  return .NoSQLDatabaseCoreValue~new(nativeValue)

::method rawAt
  use arg name
  if self~nativeRow == .nil then return .nil
  return self~nativeRow~rawAt(name)

::method valueAt
  use arg name
  item = self~at(name)
  if item == .nil then return .nil
  return item~value

::class NoSQLDatabaseCoreColumnMetadata public
::attribute nativeMetadata
::attribute name
::attribute engineType
::attribute databaseType
::attribute nullable
::attribute ordinal
::attribute geometryType
::attribute srid

::method init
  use arg nativeMetadata = .nil, name = "", engineType = "", databaseType = .nil, nullable = .true, ordinal = 0, geometryType = "", srid = 0
  self~nativeMetadata = nativeMetadata
  if nativeMetadata \== .nil then do
    self~name = nativeMetadata~name
    self~engineType = nativeMetadata~nativeType
    self~databaseType = nativeMetadata~commonType
    self~nullable = nativeMetadata~nullable
    self~ordinal = nativeMetadata~ordinalPosition
    self~geometryType = ""
    self~srid = 0
    if nativeMetadata~hasMethod("geometryType") then self~geometryType = nativeMetadata~geometryType
    if nativeMetadata~hasMethod("srid") then self~srid = nativeMetadata~srid
  end
  else do
    self~name = name
    self~engineType = engineType
    if databaseType == .nil then databaseType = .DatabaseType~UNKNOWN
    self~databaseType = databaseType
    self~nullable = nullable
    self~ordinal = ordinal
    self~geometryType = geometryType
    self~srid = srid
  end

::class NoSQLDatabaseCoreResultMetadata public
::attribute columns

::method init
  use arg columns = .nil
  if columns == .nil then columns = .array~new
  self~columns = columns

::method add
  use arg column
  self~columns~append(column)
  return column

::method types
  out = .array~new
  do column over self~columns
    out~append(column~databaseType)
  end
  return out

::class NoSQLDatabaseCoreResultSchema public
::attribute columns

::method init
  self~columns = .array~new

::method add
  use arg name, databaseType = .nil
  if databaseType == .nil then databaseType = .DatabaseType~UNKNOWN
  self~columns~append(.NoSQLDatabaseCoreColumnMetadata~new(.nil, name, "", databaseType, .true, self~columns~items + 1))
  return self

::method types
  out = .array~new
  do column over self~columns
    out~append(column~databaseType)
  end
  return out

::class NoSQLDatabaseCoreResult public
::attribute status
::attribute error
::attribute success
::attribute warnings
::attribute message
::attribute nativeResult
::attribute instrumentation

::method init
  use arg status = .nil, error = .nil, nativeResult = .nil, message = ""
  if status == .nil then status = .Error~SUCCESS
  if error == .nil then error = .Error~SUCCESS
  self~status = status
  self~error = error
  self~success = (status = .Error~SUCCESS)
  self~warnings = .array~new
  self~nativeResult = nativeResult
  self~message = message
  self~instrumentation = .nil
  if nativeResult \== .nil then do
    if nativeResult~hasMethod("instrumentation") then self~instrumentation = nativeResult~instrumentation
  end

::class NoSQLDatabaseCoreQueryResult subclass NoSQLDatabaseCoreResult public
::attribute columns
::attribute columnTypes
::attribute rows
::attribute rowCount
::attribute metadata
::attribute accessPath
::attribute rowsScanned
::attribute bulkDirectories private
::attribute bulkJsonDirectories private
::attribute bulkJson private

::method init
  use arg status = .nil, error = .nil, columns = .nil, rows = .nil, columnTypes = .nil, metadata = .nil, nativeResult = .nil, message = ""
  self~init:super(status, error, nativeResult, message)
  if columns == .nil then columns = .array~new
  if rows == .nil then rows = .array~new
  if columnTypes == .nil then columnTypes = .array~new
  if metadata == .nil then metadata = .NoSQLDatabaseCoreResultMetadata~new
  self~columns = columns
  self~columnTypes = columnTypes
  self~rows = rows
  self~rowCount = rows~items
  self~metadata = metadata
  self~bulkDirectories = .nil
  self~bulkJsonDirectories = .nil
  self~bulkJson = .nil
  if nativeResult == .nil then do
    self~accessPath = ""
    self~rowsScanned = 0
  end
  else do
    self~accessPath = nativeResult~accessPath
    self~rowsScanned = nativeResult~rowsScanned
  end

::method asArray
  return self~rows

::method asDirectories
  expose bulkDirectories
  if bulkDirectories \== .nil then do
    self~emitBulkEvent("MATERIALISE_CACHE_HIT", "DIRECTORY", 0, 0)
    return bulkDirectories
  end
  started = time("E")
  bulkDirectories = .DatabaseBulkMaterializer~directories(self~rows, self~metadata)
  elapsed = time("E") - started
  self~emitBulkEvent("MATERIALISE_COMPLETED", "DIRECTORY", elapsed, 0)
  return bulkDirectories

::method asJson
  expose bulkJson bulkJsonDirectories
  if bulkJson \== .nil then do
    self~emitBulkEvent("JSON_CACHE_HIT", "JSON", 0, bulkJson~length)
    return bulkJson
  end
  if bulkJsonDirectories == .nil then do
    started = time("E")
    bulkJsonDirectories = .DatabaseBulkMaterializer~jsonDirectories(self~rows, self~metadata)
    elapsed = time("E") - started
    self~emitBulkEvent("MATERIALISE_COMPLETED", "JSON", elapsed, 0)
  end
  started = time("E")
  bulkJson = .json~toJSON(bulkJsonDirectories)
  elapsed = time("E") - started
  self~emitBulkEvent("JSON_COMPLETED", "JSON", elapsed, bulkJson~length)
  return bulkJson

::method emitBulkEvent private
  use arg eventName, projection, seconds = 0, bytes = 0
  if self~instrumentation == .nil then return
  if \self~instrumentation~hasMethod("databaseEvent") then return
  data = .directory~new
  rows = self~rows~items
  fields = self~columns~items
  if fields = 0 & rows > 0 then do
    firstRow = self~rows[1]
    if firstRow~hasMethod("nativeRow") then do
      native = firstRow~nativeRow
      if native \== .nil then if native~hasMethod("values") then fields = native~values~items
    end
  end
  data["rows"] = rows
  data["fields"] = fields
  data["values"] = rows * fields
  data["seconds"] = seconds
  data["bytes"] = bytes
  data["projection"] = projection
  self~instrumentation~databaseEvent(.NoSQLServerBuild~PRODUCT, eventName, data)
  return

::class NoSQLDatabaseCoreMutationResult subclass NoSQLDatabaseCoreResult public
::attribute affectedRows
::attribute generatedKey

::method init
  use arg status = .nil, error = .nil, affectedRows = 0, generatedKey = .nil, nativeResult = .nil, message = ""
  self~init:super(status, error, nativeResult, message)
  self~affectedRows = affectedRows
  self~generatedKey = generatedKey

::class NoSQLDatabaseCoreTransactionResult subclass NoSQLDatabaseCoreResult public
::attribute outcome
::attribute operationCount
::attribute attemptCount
::attribute mutationResults

::method init
  use arg outcome = .nil, error = .nil, operationCount = 0, attemptCount = 1, mutationResults = .nil, nativeResult = .nil, message = ""
  if outcome == .nil then outcome = .Error~UNKNOWN
  if error == .nil then error = .Error~SUCCESS
  if outcome = .Error~COMMITTED then status = .Error~SUCCESS
  else status = outcome
  if mutationResults == .nil then mutationResults = .array~new
  self~init:super(status, error, nativeResult, message)
  self~outcome = outcome
  self~operationCount = operationCount
  self~attemptCount = attemptCount
  self~mutationResults = mutationResults

::method committed
  return self~outcome = .Error~COMMITTED

::method rolledBack
  return self~outcome = .Error~ROLLEDBACK

::method retried
  return self~attemptCount > 1

::class NoSQLDatabaseCoreDeferredResult public
::attribute result
::attribute resolved
::attribute resultSchema

::method init
  use arg resultSchema = .nil
  self~result = .nil
  self~resolved = .false
  self~resultSchema = resultSchema

::method resolve
  use arg value
  self~result = value
  self~resolved = .true
  return value

::class NoSQLDatabaseCorePreparedStatement public
::attribute name
::attribute sql
::attribute scope
::attribute parameterCount
::attribute status
::attribute error

::method init
  use arg name, sql, scope = "transaction", status = .nil, error = .nil
  if status == .nil then status = .Error~SUCCESS
  if error == .nil then error = .Error~SUCCESS
  self~name = name~string
  self~sql = sql~string
  self~scope = scope~string
  self~parameterCount = .DatabaseParameterBinder~countPlaceholders(sql)
  self~status = status
  self~error = error

::class NoSQLDatabaseCorePreparedBatch public
::attribute statement
::attribute parameterSets

::method init
  use arg statement
  self~statement = statement
  self~parameterSets = .array~new

::method add
  use arg parameters
  self~parameterSets~append(parameters)
  return parameters

::method count
  return self~parameterSets~items

::class NoSQLDatabaseCoreSavepoint public
::attribute name
::attribute operationCount
::attribute transactionToken

::method init
  use arg name, operationCount, transactionToken
  self~name = name
  self~operationCount = operationCount
  self~transactionToken = transactionToken

::class NoSQLDatabaseCoreTransaction public
::attribute adapter
::attribute engine
::attribute operations
::attribute deferredResults
::attribute prepared
::attribute savepoints
::attribute state
::attribute retryAttempts
::attribute isolationLevel
::attribute accessMode
::attribute token
::attribute firstNativeTransaction
::attribute logicalOperationCount

::method init
  use arg adapter
  self~adapter = adapter
  self~engine = adapter~engine
  self~operations = .array~new
  self~deferredResults = .array~new
  self~prepared = .table~new
  self~savepoints = .table~new
  self~state = "building"
  self~retryAttempts = 1
  self~isolationLevel = .NoSQLDatabaseCoreIsolation~DEFAULT
  self~accessMode = .NoSQLDatabaseCoreAccessMode~DEFAULT
  self~token = .DateTime~new~string || "-" || random(100000,999999)
  self~firstNativeTransaction = self~engine~transaction
  self~logicalOperationCount = 0

::method isolation
  use arg level
  if self~state \= "building" then return .Error~INVALIDSTATE
  if level = .NoSQLDatabaseCoreIsolation~DEFAULT | level = .NoSQLDatabaseCoreIsolation~SERIALIZABLE then do
    self~isolationLevel = level
    return .Error~SUCCESS
  end
  return .Error~UNSUPPORTED

::method readOnly
  if self~state \= "building" then return .Error~INVALIDSTATE
  self~accessMode = .NoSQLDatabaseCoreAccessMode~READONLY
  return .Error~SUCCESS

::method readWrite
  if self~state \= "building" then return .Error~INVALIDSTATE
  self~accessMode = .NoSQLDatabaseCoreAccessMode~READWRITE
  return .Error~SUCCESS

::method setTimeout
  use arg seconds
  if self~state \= "building" then return .Error~INVALIDSTATE
  return .Error~UNSUPPORTED

::method setRetryAttempts
  use arg attempts
  if self~state \= "building" then return .Error~INVALIDSTATE
  if \datatype(attempts~string, "W") then return .Error~INVALIDARGUMENT
  if attempts < 1 then return .Error~INVALIDARGUMENT
  self~retryAttempts = attempts
  return .Error~SUCCESS

::method execute
  use arg sqlText
  if self~state \= "building" then return .NoSQLDatabaseCoreResult~new(.Error~NOTEXECUTED, .Error~INVALIDSTATE)
  if self~accessMode = .NoSQLDatabaseCoreAccessMode~READONLY then do
    if self~adapter~isMutationSQL(sqlText) then return .NoSQLDatabaseCoreResult~new(.Error~NOTEXECUTED, .Error~INVALIDOPERATION, .nil, "Read-only transaction rejects mutation")
  end
  op = .table~new
  op["kind"] = "EXECUTE"
  op["sql"] = sqlText
  self~operations~append(op)
  self~logicalOperationCount += 1
  return .NoSQLDatabaseCoreResult~new(.Error~NOTEXECUTED, .Error~SUCCESS, .nil, "QUEUED")

::method query
  use arg sqlText
  return self~queryWithSchema(sqlText, .nil)

::method queryWithSchema
  use arg sqlText, resultSchema
  if self~state \= "building" then return .NoSQLDatabaseCoreDeferredResult~new(resultSchema)
  ref = .NoSQLDatabaseCoreDeferredResult~new(resultSchema)
  op = .table~new
  op["kind"] = "QUERY"
  op["sql"] = sqlText
  op["deferred"] = ref
  op["schema"] = resultSchema
  self~operations~append(op)
  self~deferredResults~append(ref)
  self~logicalOperationCount += 1
  return ref

::method prepareStatement
  use arg name, sqlText, scope = "transaction"
  if self~state \= "building" then return .NoSQLDatabaseCorePreparedStatement~new(name, sqlText, scope, .Error~NOTEXECUTED, .Error~INVALIDSTATE)
  key = name~string~translate
  if self~prepared[key] \== .nil then return .NoSQLDatabaseCorePreparedStatement~new(name, sqlText, scope, .Error~NOTEXECUTED, .Error~DUPLICATEPREPARED)
  ps = .NoSQLDatabaseCorePreparedStatement~new(name, sqlText, scope)
  self~prepared[key] = ps
  self~logicalOperationCount += 1
  return ps

::method executePrepared
  use arg statement, parameters = .nil
  if self~state \= "building" then return .NoSQLDatabaseCoreResult~new(.Error~NOTEXECUTED, .Error~INVALIDSTATE)
  validation = self~validatePrepared(statement, parameters)
  if validation \== .nil then return validation
  if self~accessMode = .NoSQLDatabaseCoreAccessMode~READONLY then do
    if self~adapter~isMutationSQL(statement~sql) then return .NoSQLDatabaseCoreResult~new(.Error~NOTEXECUTED, .Error~INVALIDOPERATION, .nil, "Read-only transaction rejects prepared mutation")
  end
  op = .table~new
  op["kind"] = "PREPARED"
  op["statement"] = statement
  op["parameters"] = self~normalizeParameters(parameters)
  self~operations~append(op)
  self~logicalOperationCount += 1
  return .NoSQLDatabaseCoreResult~new(.Error~NOTEXECUTED, .Error~SUCCESS, .nil, "QUEUED")

::method queryPrepared
  use arg statement, parameters = .nil
  if self~state \= "building" then return .NoSQLDatabaseCoreDeferredResult~new
  validation = self~validatePrepared(statement, parameters)
  if validation \== .nil then return .NoSQLDatabaseCoreDeferredResult~new
  ref = .NoSQLDatabaseCoreDeferredResult~new
  op = .table~new
  op["kind"] = "QUERY_PREPARED"
  op["statement"] = statement
  op["parameters"] = self~normalizeParameters(parameters)
  op["deferred"] = ref
  op["schema"] = .nil
  self~operations~append(op)
  self~deferredResults~append(ref)
  self~logicalOperationCount += 1
  return ref

::method prepareBatch
  use arg statement
  return .NoSQLDatabaseCorePreparedBatch~new(statement)

::method executePreparedBatch
  use arg batch
  if self~state \= "building" then return .NoSQLDatabaseCoreResult~new(.Error~NOTEXECUTED, .Error~INVALIDSTATE)
  if batch == .nil then return .NoSQLDatabaseCoreResult~new(.Error~NOTEXECUTED, .Error~PREPAREFAILED)
  do params over batch~parameterSets
    validation = self~validatePrepared(batch~statement, params)
    if validation \== .nil then return validation
  end
  if self~accessMode = .NoSQLDatabaseCoreAccessMode~READONLY then do
    if self~adapter~isMutationSQL(batch~statement~sql) then return .NoSQLDatabaseCoreResult~new(.Error~NOTEXECUTED, .Error~INVALIDOPERATION)
  end
  op = .table~new
  op["kind"] = "PREPARED_BATCH"
  op["batch"] = batch
  self~operations~append(op)
  self~logicalOperationCount += 1
  return .NoSQLDatabaseCoreResult~new(.Error~NOTEXECUTED, .Error~SUCCESS, .nil, "QUEUED")

::method savepoint
  use arg name = ""
  if self~state \= "building" then return .NoSQLDatabaseCoreResult~new(.Error~NOTEXECUTED, .Error~INVALIDSTATE)
  if name = "" then name = "sp_" || (self~savepoints~items + 1)
  key = name~string~translate
  if self~savepoints[key] \== .nil then return .NoSQLDatabaseCoreResult~new(.Error~NOTEXECUTED, .Error~INVALIDSAVEPOINT)
  sp = .NoSQLDatabaseCoreSavepoint~new(name, self~operations~items, self~token)
  self~savepoints[key] = sp
  self~logicalOperationCount += 1
  return sp

::method rollbackTo
  use arg savepoint
  if self~state \= "building" then return .NoSQLDatabaseCoreResult~new(.Error~NOTEXECUTED, .Error~INVALIDSTATE)
  if savepoint == .nil then return .NoSQLDatabaseCoreResult~new(.Error~NOTEXECUTED, .Error~INVALIDSAVEPOINT)
  if \savepoint~isA(.NoSQLDatabaseCoreSavepoint) then return .NoSQLDatabaseCoreResult~new(.Error~NOTEXECUTED, .Error~INVALIDSAVEPOINT)
  if savepoint~transactionToken \= self~token then return .NoSQLDatabaseCoreResult~new(.Error~NOTEXECUTED, .Error~INVALIDSAVEPOINT)
  target = self~savepoints[savepoint~name~translate]
  if target == .nil then return .NoSQLDatabaseCoreResult~new(.Error~NOTEXECUTED, .Error~INVALIDSAVEPOINT)
  keep = .array~new
  do i = 1 to savepoint~operationCount
    keep~append(self~operations[i])
  end
  self~operations = keep
  self~logicalOperationCount += 1
  keys = self~savepoints~allIndexes
  do key over keys
    if self~savepoints[key]~operationCount > savepoint~operationCount then self~savepoints~remove(key)
  end
  return .NoSQLDatabaseCoreResult~new(.Error~NOTEXECUTED, .Error~SUCCESS, .nil, "STAGED STATE REWOUND")

::method rollback
  if self~state \= "building" then return .NoSQLDatabaseCoreTransactionResult~new(.Error~UNKNOWN, .Error~INVALIDSTATE, self~logicalOperationCount, 0)
  self~state = "rolled-back"
  self~firstNativeTransaction~rollback
  return .NoSQLDatabaseCoreTransactionResult~new(.Error~NOTEXECUTED, .Error~SUCCESS, self~logicalOperationCount, 0)

::method commit
  if self~state \= "building" then return .NoSQLDatabaseCoreTransactionResult~new(.Error~NOTEXECUTED, .Error~INVALIDSTATE, self~logicalOperationCount, 0)
  self~state = "executing"
  lastNative = .nil
  do attempt = 1 to self~retryAttempts
    if attempt = 1 then nativeTx = self~firstNativeTransaction
    else nativeTx = self~engine~transaction
    nativePrepared = .table~new
    nativeDeferred = .array~new

    -- Declarations are recreated for each whole-transaction attempt.
    keys = self~prepared~allIndexes
    do key over keys
      ps = self~prepared[key]
      nativePs = nativeTx~prepareStatement(ps~name, ps~sql)
      if nativePs~error \= .Error~SUCCESS then do
        self~state = "failed"
        return .NoSQLDatabaseCoreTransactionResult~new(.Error~NOTEXECUTED, nativePs~error, self~logicalOperationCount, attempt)
      end
      nativePrepared[key] = nativePs
    end

    replayError = .nil
    do op over self~operations
      kind = op["kind"]
      select
        when kind = "EXECUTE" then queued = nativeTx~execute(op["sql"])
        when kind = "QUERY" then do
          nref = nativeTx~query(op["sql"])
          pair = .table~new; pair["native"] = nref; pair["compat"] = op["deferred"]; pair["schema"] = op["schema"]; pair["sql"] = op["sql"]
          nativeDeferred~append(pair)
          queued = .nil
        end
        when kind = "PREPARED" then queued = nativeTx~executePrepared(nativePrepared[op["statement"]~name~translate], op["parameters"])
        when kind = "QUERY_PREPARED" then do
          nativePs = nativePrepared[op["statement"]~name~translate]
          bound = .DatabaseParameterBinder~bind(nativePs, op["parameters"])
          if bound~isA(.DatabaseResult) then queued = bound
          else do
            nref = nativeTx~query(bound)
            pair = .table~new; pair["native"] = nref; pair["compat"] = op["deferred"]; pair["schema"] = op["schema"]; pair["sql"] = bound
            nativeDeferred~append(pair)
            queued = .nil
          end
        end
        when kind = "PREPARED_BATCH" then do
          nativePs = nativePrepared[op["batch"]~statement~name~translate]
          nb = nativeTx~prepareBatch(nativePs)
          do params over op["batch"]~parameterSets
            nb~add(params)
          end
          queued = nativeTx~executePreparedBatch(nb)
        end
        otherwise queued = .NoSQLDatabaseCoreResult~new(.Error~NOTEXECUTED, .Error~INVALIDOPERATION)
      end
      if queued \== .nil then do
        if queued~error \= .Error~SUCCESS then do
          replayError = queued~error
          leave
        end
      end
    end
    if replayError \== .nil then do
      nativeTx~rollback
      self~state = "failed"
      return .NoSQLDatabaseCoreTransactionResult~new(.Error~NOTEXECUTED, replayError, self~logicalOperationCount, attempt)
    end

    nativeResult = nativeTx~commit
    lastNative = nativeResult
    mappedError = self~adapter~mapNativeError(nativeResult)
    if nativeResult~status = .Error~COMMITTED then do
      mutationResults = self~adapter~adaptMutationResults(nativeTx~lastMutationResults)
      do pair over nativeDeferred
        qr = self~adapter~adaptQueryResult(pair["native"], pair["schema"], pair["sql"])
        pair["compat"]~resolve(qr)
      end
      self~state = "committed"
      return .NoSQLDatabaseCoreTransactionResult~new(.Error~COMMITTED, .Error~SUCCESS, self~logicalOperationCount, attempt, mutationResults, nativeResult, nativeResult~message)
    end

    retryable = (mappedError = .Error~SERIALIZATIONFAILURE | mappedError = .Error~DEADLOCK | mappedError = .Error~LOCKTIMEOUT)
    if \retryable | attempt >= self~retryAttempts then do
      if nativeResult~status = .Error~NOTEXECUTED then outcome = .Error~NOTEXECUTED
      else outcome = .Error~ROLLEDBACK
      self~state = "failed"
      return .NoSQLDatabaseCoreTransactionResult~new(outcome, mappedError, self~logicalOperationCount, attempt, .array~new, nativeResult, nativeResult~message)
    end
  end
  self~state = "failed"
  return .NoSQLDatabaseCoreTransactionResult~new(.Error~ROLLEDBACK, .Error~TRANSACTIONFAILED, self~logicalOperationCount, self~retryAttempts, .array~new, lastNative)

::method validatePrepared private
  use arg statement, parameters
  if statement == .nil then return .NoSQLDatabaseCoreResult~new(.Error~NOTEXECUTED, .Error~PREPAREFAILED)
  if \statement~isA(.NoSQLDatabaseCorePreparedStatement) then return .NoSQLDatabaseCoreResult~new(.Error~NOTEXECUTED, .Error~PREPAREFAILED)
  if statement~error \= .Error~SUCCESS then return .NoSQLDatabaseCoreResult~new(.Error~NOTEXECUTED, statement~error)
  declared = self~prepared[statement~name~translate]
  if declared == .nil then return .NoSQLDatabaseCoreResult~new(.Error~NOTEXECUTED, .Error~PREPAREFAILED)
  params = self~normalizeParameters(parameters)
  if params~items \= statement~parameterCount then return .NoSQLDatabaseCoreResult~new(.Error~NOTEXECUTED, .Error~PARAMETERCOUNT)
  do parameter over params
    if parameter~isA(.DatabaseValue) then do
      if parameter~typeName~startsWith("INVALID:") then return .NoSQLDatabaseCoreResult~new(.Error~NOTEXECUTED, .Error~INVALIDPARAMETER)
    end
  end
  return .nil

::method normalizeParameters private
  use arg parameters
  if parameters == .nil then return .array~new
  if parameters~isA(.Array) then return parameters
  out = .array~new
  out~append(parameters)
  return out

::class NoSQLDatabaseCoreSourceKind public
::constant DATABASE "DATABASE"
::constant TABLE    "TABLE"

::class NoSQLDatabaseCoreCapability public
::constant TRANSACTIONS                "TRANSACTIONS"
::constant SAVEPOINTS                  "SAVEPOINTS"
::constant PREPAREDSTATEMENTS          "PREPAREDSTATEMENTS"
::constant PREPAREDBATCH               "PREPAREDBATCH"
::constant TYPEDRESULTS                "TYPEDRESULTS"
::constant RESULTMETADATA              "RESULTMETADATA"
::constant RESULTSCHEMA                "RESULTSCHEMA"
::constant MUTATIONRESULTS             "MUTATIONRESULTS"
::constant PREPAREDMUTATIONRESULTS     "PREPAREDMUTATIONRESULTS"
::constant GENERATEDKEYS               "GENERATEDKEYS"
::constant TRANSACTIONRETRY            "TRANSACTIONRETRY"
::constant TRANSACTIONREADONLY         "TRANSACTIONREADONLY"
::constant TRANSACTIONISOLATION        "TRANSACTIONISOLATION"
::constant TRANSACTIONTIMEOUT          "TRANSACTIONTIMEOUT"
::constant SPATIALTYPES                "SPATIALTYPES"
::constant SPATIALFUNCTIONS            "SPATIALFUNCTIONS"
::constant TABLEDISCOVERY              "TABLEDISCOVERY"
::constant DISTINCT                    "DISTINCT"
::constant BULKRESULTMATERIALISATION    "BULK_RESULT_MATERIALISATION"
::constant BULKJSONRESULT               "BULK_JSON_RESULT"

::class NoSQLDatabaseCoreCapabilities public
::attribute values
::method init
  self~values = .set~new
::method add
  use arg capability
  self~values~put(capability)
  return self
::method supports
  use arg capability
  return self~values~hasIndex(capability)
::method all
  return self~values~makeArray

::class NoSQLDatabaseCoreEndpointIdentity public
::attribute protocol
::attribute product
::attribute version
::attribute rawVersion
::method init
  use arg protocol = "", product = "", version = "", rawVersion = ""
  self~protocol = protocol
  self~product = product
  self~version = version
  self~rawVersion = rawVersion
::method string
  return self~protocol || ":" || self~product || ":" || self~version

::class NoSQLDatabaseCoreSourceIdentity public
::attribute sourceKind
::attribute engineName
::attribute name
::attribute endpointIdentity
::method init
  use arg sourceKind = .nil, engineName = "", name = "", endpointIdentity = .nil
  if sourceKind == .nil then sourceKind = .NoSQLDatabaseCoreSourceKind~DATABASE
  self~sourceKind = sourceKind
  self~engineName = engineName
  self~name = name
  self~endpointIdentity = endpointIdentity
::method protocol
  if self~endpointIdentity == .nil then return self~engineName
  return self~endpointIdentity~protocol
::method product
  if self~endpointIdentity == .nil then return self~engineName
  return self~endpointIdentity~product
::method version
  if self~endpointIdentity == .nil then return ""
  return self~endpointIdentity~version
::method string
  base = self~sourceKind || ":" || self~engineName || ":" || self~name
  if self~endpointIdentity == .nil then return base
  return base || ":" || self~endpointIdentity~product

::class NoSQLDatabaseCoreRelationDescriptor public
::attribute schemaName
::attribute name
::attribute relationType
::method init
  use arg schemaName = "", name = "", relationType = ""
  self~schemaName = schemaName
  self~name = name
  self~relationType = relationType
::method qualifiedName
  if self~schemaName = "" then return self~name
  return self~schemaName || "." || self~name
::method string
  return self~qualifiedName

::class NoSQLDatabaseRuntimeEvidenceProjection public
::attribute database

::method init
  use arg database
  self~database = database

::method lines
  out = .array~new
  v = self~database~version
  out~append("DATABASE PRODUCT " || v~product)
  out~append("DATABASE VERSION " || v~release)
  out~append("DATABASE SQL_LEVEL " || v~sqlLevel)
  out~append("DATABASE CAPABILITY_DISTINCT " || self~truthWord(self~database~supports(.NoSQLDatabaseCoreCapability~DISTINCT)))
  out~append("DATABASE CAPABILITY_BULK_RESULT_MATERIALISATION " || self~truthWord(self~database~supports(.NoSQLDatabaseCoreCapability~BULKRESULTMATERIALISATION)))
  out~append("DATABASE CAPABILITY_BULK_JSON_RESULT " || self~truthWord(self~database~supports(.NoSQLDatabaseCoreCapability~BULKJSONRESULT)))
  return out

::method truthWord private
  use arg value
  if value then return "TRUE"
  return "FALSE"

::class NoSQLDatabaseRelationalSource public
::attribute database
::method init
  use arg database
  self~database = database
::method endpointIdentity
  return self~database~endpointIdentity
::method identity
  endpoint = self~endpointIdentity
  return .NoSQLDatabaseCoreSourceIdentity~new(.NoSQLDatabaseCoreSourceKind~DATABASE, self~database~engineName, self~database~databaseName, endpoint)
::method capabilities
  return self~database~capabilities
::method supports
  use arg capability
  return self~database~supports(capability)
::method tables
  return self~database~tables
::method table
  use arg tableName
  return .NoSQLDatabaseTableSource~new(self~database, tableName, self)

::class NoSQLDatabaseTableSource public
::attribute database
::attribute tableName
::attribute parentSource
::method init
  use arg database, tableName, parentSource = .nil
  self~database = database
  self~tableName = tableName
  if parentSource == .nil then parentSource = .NoSQLDatabaseRelationalSource~new(database)
  self~parentSource = parentSource
::method endpointIdentity
  return self~parentSource~endpointIdentity
::method identity
  endpoint = self~endpointIdentity
  return .NoSQLDatabaseCoreSourceIdentity~new(.NoSQLDatabaseCoreSourceKind~TABLE, self~database~engineName, self~tableName, endpoint)
::method capabilities
  return self~database~capabilities
::method supports
  use arg capability
  return self~database~supports(capability)
::method metadata
  return self~database~tableMetadata(self~tableName)
::method rows
  return self~database~queryTable(self~tableName)
::method query
  use arg sqlText
  return self~database~query(sqlText)
::method describe
  description = .directory~new
  sourceIdentity = self~identity
  sourceCapabilities = self~capabilities
  description["name"] = self~tableName
  description["engine"] = sourceIdentity~engineName
  description["protocol"] = sourceIdentity~protocol
  description["product"] = sourceIdentity~product
  description["version"] = sourceIdentity~version
  description["capabilities"] = sourceCapabilities~all
  description["metadata"] = self~metadata
  return description

::class NoSQLDatabaseCoreAdapter subclass NoSQLAlchemyObject public
::attribute engine

::method init
  use arg engine, alchemySealer = .nil, alchemyAuthority = .nil
  self~init:super("DATABASE_CORE_ADAPTER", alchemySealer, alchemyAuthority)
  self~registerNoSQLMethod("QUERYTABLE", "query one relational source through Database Core", "READ")
  self~registerNoSQLMethod("EXECUTE", "execute through the Database Core adapter", "UNKNOWN")
  self~registerNoSQLMethod("TRANSACTION", "begin a Database Core transaction", "MUTATE")
  self~engine = engine

::method version
  return self~engine~version

::method engineName
  v = self~version
  if v~engine == .nil then return "nosqlserver"
  return v~engine~string~lower

::method databaseName
  if self~engine~hasMethod("readCatalog") then do
    catalog = self~engine~readCatalog
    if catalog \== .nil then do
      if catalog~hasIndex("name") then do
        name = catalog["name"]
        if name \== .nil then return name~string
      end
    end
  end
  return self~version~product

::method endpointIdentity
  v = self~version
  protocol = self~engineName
  return .NoSQLDatabaseCoreEndpointIdentity~new(protocol, v~product, v~release, v~string)

::method capabilities
  caps = .NoSQLDatabaseCoreCapabilities~new
  caps~add(.NoSQLDatabaseCoreCapability~TYPEDRESULTS)
  caps~add(.NoSQLDatabaseCoreCapability~RESULTMETADATA)
  caps~add(.NoSQLDatabaseCoreCapability~RESULTSCHEMA)
  caps~add(.NoSQLDatabaseCoreCapability~TABLEDISCOVERY)
  if self~version~supports("DISTINCT") then caps~add(.NoSQLDatabaseCoreCapability~DISTINCT)
  if self~version~supports("BULK_RESULT_MATERIALISATION") then caps~add(.NoSQLDatabaseCoreCapability~BULKRESULTMATERIALISATION)
  if self~version~supports("BULK_JSON_RESULT") then caps~add(.NoSQLDatabaseCoreCapability~BULKJSONRESULT)
  if self~version~supports("MUTATION_RESULTS") then caps~add(.NoSQLDatabaseCoreCapability~MUTATIONRESULTS)
  if self~version~supports("PREPARED_MUTATION_RESULTS") then caps~add(.NoSQLDatabaseCoreCapability~PREPAREDMUTATIONRESULTS)
  if self~version~supports("PREPARED_STATEMENTS") then caps~add(.NoSQLDatabaseCoreCapability~PREPAREDSTATEMENTS)
  if self~version~supports("PREPARED_BATCH") then caps~add(.NoSQLDatabaseCoreCapability~PREPAREDBATCH)
  if self~version~supports("TRANSACTIONS") then caps~add(.NoSQLDatabaseCoreCapability~TRANSACTIONS)
  if self~version~supports("SAVEPOINTS") then caps~add(.NoSQLDatabaseCoreCapability~SAVEPOINTS)
  if self~version~supports("TRANSACTION_RETRY") then caps~add(.NoSQLDatabaseCoreCapability~TRANSACTIONRETRY)
  if self~version~supports("TRANSACTION_READ_ONLY") then caps~add(.NoSQLDatabaseCoreCapability~TRANSACTIONREADONLY)
  if self~version~supports("TRANSACTION_ISOLATION") then caps~add(.NoSQLDatabaseCoreCapability~TRANSACTIONISOLATION)
  if self~version~supports("GEOMETRY_TYPED_VALUE") then caps~add(.NoSQLDatabaseCoreCapability~SPATIALTYPES)
  return caps

::method supports
  use arg capability
  return self~capabilities~supports(capability)

::method tables
  out = .array~new
  if \self~engine~hasMethod("readCatalog") then return out
  catalog = self~engine~readCatalog
  if catalog == .nil then return out
  names = catalog["tables"]
  if names == .nil then return out
  do name over names
    out~append(.NoSQLDatabaseCoreRelationDescriptor~new("", name~string, "BASE TABLE"))
  end
  return out

::method relationalSource
  return .NoSQLDatabaseRelationalSource~new(self)

::method tableSource
  use arg tableName
  return self~relationalSource~table(tableName)

::method transaction
  return .NoSQLDatabaseCoreTransaction~new(self)

::method resultSchema
  return .NoSQLDatabaseCoreResultSchema~new

::method execute
  use arg sqlText
  tx = self~transaction
  queued = tx~execute(sqlText)
  if queued~error \= .Error~SUCCESS then return queued
  return tx~commit

::method query
  use arg sqlText
  nativeResult = self~engine~query(sqlText)
  return self~adaptQueryResult(nativeResult, .nil, sqlText)

::method queryWithSchema
  use arg sqlText, resultSchema
  nativeResult = self~engine~query(sqlText)
  return self~adaptQueryResult(nativeResult, resultSchema, sqlText)

::method tableMetadata
  use arg tableName
  nativeMetadata = self~engine~tableMetadata(tableName)
  if nativeMetadata == .nil then return .NoSQLDatabaseCoreResultMetadata~new
  cols = .array~new
  do column over nativeMetadata~columns
    cols~append(.NoSQLDatabaseCoreColumnMetadata~new(column))
  end
  return .NoSQLDatabaseCoreResultMetadata~new(cols)

::method queryTable
  use arg tableName
  metadata = self~tableMetadata(tableName)
  schema = .NoSQLDatabaseCoreResultSchema~new
  do column over metadata~columns
    schema~add(column~name, column~databaseType)
  end
  return self~queryWithSchema("SELECT * FROM " || tableName, schema)

::method isMutationSQL
  use arg sqlText
  upper = sqlText~string~strip~translate
  if upper~startsWith("INSERT ") then return .true
  if upper~startsWith("UPDATE ") then return .true
  if upper~startsWith("DELETE ") then return .true
  if upper~startsWith("CREATE ") then return .true
  if upper~startsWith("DROP ") then return .true
  return .false

::method mapNativeError
  use arg nativeResult
  if nativeResult == .nil then return .Error~UNKNOWN
  message = nativeResult~message~string~translate
  if message~pos("DATABASE CHANGED AFTER TRANSACTION BEGAN") > 0 then return .Error~SERIALIZATIONFAILURE
  if message~pos("DATABASE CHANGED DURING TRANSACTION COMMIT") > 0 then return .Error~SERIALIZATIONFAILURE
  if message~pos("DATABASE CHANGED DURING TRANSACTION PUBLICATION") > 0 then return .Error~SERIALIZATIONFAILURE
  return nativeResult~error

::method adaptMutationResults
  use arg nativeResults
  out = .array~new
  if nativeResults == .nil then return out
  do nativeResult over nativeResults
    out~append(.NoSQLDatabaseCoreMutationResult~new(.Error~SUCCESS, .Error~SUCCESS, nativeResult~affectedRows, .nil, nativeResult, nativeResult~message))
  end
  return out

::method adaptQueryResult
  use arg nativeResult, resultSchema = .nil, sqlText = ""
  if nativeResult == .nil then return .NoSQLDatabaseCoreQueryResult~new(.Error~FAILED, .Error~DATABASEERROR)
  if nativeResult~status \= .Error~SUCCESS then return .NoSQLDatabaseCoreQueryResult~new(nativeResult~status, self~mapNativeError(nativeResult), .nil, .nil, .nil, .nil, nativeResult, nativeResult~message)

  names = self~projectionNames(sqlText, nativeResult, resultSchema)
  metadata = self~adaptMetadata(nativeResult~metadata, names, sqlText)
  nativeTypes = metadata~types
  requestedTypes = .array~new
  if resultSchema \== .nil then requestedTypes = resultSchema~types
  rows = .array~new
  outputTypes = .array~new

  do i = 1 to names~items
    requested = .DatabaseType~UNKNOWN
    if i <= requestedTypes~items then requested = requestedTypes[i]
    nativeType = .DatabaseType~UNKNOWN
    if i <= nativeTypes~items then nativeType = nativeTypes[i]
    if requested \= .DatabaseType~UNKNOWN & nativeType \= .DatabaseType~UNKNOWN & requested \= nativeType then do
      return .NoSQLDatabaseCoreQueryResult~new(.Error~FAILED, .Error~INVALIDPARAMETER, names, .array~new, requestedTypes, metadata, nativeResult, "Explicit result schema contradicts native metadata at ordinal " || i)
    end
    if requested = .DatabaseType~UNKNOWN then outputTypes~append(nativeType)
    else outputTypes~append(requested)
  end

  do nativeRow over nativeResult~rows
    adaptedNative = self~coerceRow(nativeRow, names, outputTypes)
    if adaptedNative == .nil then return .NoSQLDatabaseCoreQueryResult~new(.Error~FAILED, .Error~INVALIDPARAMETER, names, .array~new, outputTypes, metadata, nativeResult, "Typed result conversion failed")
    rows~append(.NoSQLDatabaseCoreRow~new(adaptedNative, names))
  end
  return .NoSQLDatabaseCoreQueryResult~new(.Error~SUCCESS, .Error~SUCCESS, names, rows, outputTypes, metadata, nativeResult, nativeResult~message)

::method adaptMetadata private
  use arg nativeMetadata, names, sqlText = ""
  cols = .array~new
  if nativeMetadata \== .nil then do
    do column over nativeMetadata~columns
      cols~append(.NoSQLDatabaseCoreColumnMetadata~new(column))
    end
    return .NoSQLDatabaseCoreResultMetadata~new(cols)
  end

  inferred = self~inferSimpleTableMetadata(sqlText, names)
  if inferred \== .nil then return inferred

  do i = 1 to names~items
    cols~append(.NoSQLDatabaseCoreColumnMetadata~new(.nil, names[i], "", .DatabaseType~UNKNOWN, .true, i))
  end
  return .NoSQLDatabaseCoreResultMetadata~new(cols)

::method inferSimpleTableMetadata private
  use arg sqlText, names
  text = sqlText~string~strip
  if \text~translate~startsWith("SELECT ") then return .nil
  fromPos = self~topLevelKeywordPos(text, " FROM ", 8)
  if fromPos = 0 then return .nil
  rest = text~substr(fromPos + 6)~strip
  upperRest = rest~translate
  cut = rest~length + 1
  do keyword over " WHERE | GROUP BY | HAVING | ORDER BY | LIMIT | OFFSET | JOIN | LEFT JOIN | RIGHT JOIN | FULL JOIN "~makeArray("|")
    k = keyword~strip
    pos = self~topLevelKeywordPos(" " || rest, " " || k || " ", 1)
    if pos > 0 then do
      adjusted = pos
      if adjusted < cut then cut = adjusted
    end
  end
  fromPart = rest~left(cut - 1)~strip
  if fromPart~pos(",") > 0 | fromPart~left(1) = "(" then return .nil
  tableName = fromPart~word(1)
  if tableName = "" then return .nil
  nativeTableMeta = self~engine~tableMetadata(tableName)
  if nativeTableMeta == .nil then return .nil
  byName = .table~new
  do column over nativeTableMeta~columns
    byName[column~name~translate] = column
  end
  out = .array~new
  do i = 1 to names~items
    outputName = names[i]
    sourceName = outputName
    dot = sourceName~lastPos(".")
    if dot > 0 then sourceName = sourceName~substr(dot + 1)
    nativeCol = byName[sourceName~translate]
    if nativeCol == .nil then out~append(.NoSQLDatabaseCoreColumnMetadata~new(.nil, outputName, "", .DatabaseType~UNKNOWN, .true, i))
    else do
      geometryType = ""
      srid = 0
      if nativeCol~hasMethod("geometryType") then geometryType = nativeCol~geometryType
      if nativeCol~hasMethod("srid") then srid = nativeCol~srid
      out~append(.NoSQLDatabaseCoreColumnMetadata~new(.nil, outputName, nativeCol~nativeType, nativeCol~commonType, nativeCol~nullable, i, geometryType, srid))
    end
  end
  return .NoSQLDatabaseCoreResultMetadata~new(out)

::method coerceRow private
  use arg nativeRow, names, types
  values = .table~new
  raws = .table~new
  typeNames = .table~new
  do i = 1 to names~items
    name = names[i]
    raw = nativeRow~rawAt(name)
    if raw == .nil then raw = nativeRow~at(name)
    requested = types[i]
    typed = self~coerceValue(raw, requested)
    if typed == .nil then return .nil
    values[name] = typed~value
    raws[name] = typed~rawValue
    typeNames[name] = typed~typeName
  end
  return .DatabaseRow~new(values, raws, typeNames)

::method coerceValue private
  use arg raw, requested
  if raw == .nil then return .DatabaseValue~nullValue
  select
    when requested = .DatabaseType~INTEGER then out = .DatabaseValue~integer(raw)
    when requested = .DatabaseType~DECIMAL then out = .DatabaseValue~decimal(raw)
    when requested = .DatabaseType~BOOLEAN then out = .DatabaseValue~boolean(raw)
    when requested = .DatabaseType~VARCHAR then out = .DatabaseValue~varchar(raw)
    when requested = .DatabaseType~DATE then out = .DatabaseValue~date(raw)
    when requested = .DatabaseType~DATETIME then out = .DatabaseValue~datetime(raw)
    when requested = .DatabaseType~BLOB then out = .DatabaseValue~blob(raw)
    when requested = .DatabaseType~GEOMETRY then do
      if raw~isA(.GeoPackageGeometry) then out = .DatabaseGeometryValue~new(raw~hex, raw~geometryType, raw~srid, .DatabaseSpatialEncoding~GPKGBLOBHEX, raw)
      else if raw~isA(.DatabaseGeometryValue) then out = raw
      else out = .DatabaseGeometryValue~new(raw~string)
    end
    otherwise out = .DatabaseValue~unknown(raw)
  end
  if out~typeName~startsWith("INVALID:") then return .nil
  return out

::method projectionNames private
  use arg sqlText, nativeResult, resultSchema
  if resultSchema \== .nil then do
    schemaNames = .array~new
    do column over resultSchema~columns
      schemaNames~append(column~name)
    end
    if schemaNames~items > 0 then do
      parsed = self~parseProjectionNames(sqlText)
      if parsed~items = schemaNames~items then return parsed
      upperSql = sqlText~string~strip~translate
      if upperSql~startsWith("SELECT * FROM ") then return schemaNames
    end
  end
  parsed = self~parseProjectionNames(sqlText)
  if parsed~items > 0 then return parsed
  if nativeResult~metadata \== .nil then do
    names = .array~new
    do column over nativeResult~metadata~columns
      names~append(column~name)
    end
    return names
  end
  return .array~new

::method parseProjectionNames private
  use arg sqlText
  out = .array~new
  text = sqlText~string~strip
  upper = text~translate
  if \upper~startsWith("SELECT ") then return out
  fromPos = self~topLevelKeywordPos(text, " FROM ", 8)
  if fromPos = 0 then return out
  projection = text~substr(8, fromPos - 8)~strip
  if projection~translate~startsWith("DISTINCT ") then projection = projection~substr(10)~strip
  items = self~splitTopLevelComma(projection)
  do item over items
    spec = item~strip
    up = spec~translate
    asPos = self~topLevelLastAs(spec)
    if asPos > 0 then name = spec~substr(asPos + 4)~strip
    else do
      if spec = "*" then return .array~new
      name = spec
    end
    out~append(name)
  end
  return out

::method topLevelLastAs private
  use arg text
  upper = text~translate
  depth = 0; quote = ""; last = 0; i = 1
  do while i <= text~length - 3
    ch = text~substr(i,1)
    if quote \= "" then do
      if ch = quote then quote = ""
      i += 1; iterate
    end
    if ch = "'" | ch = '"' then do; quote = ch; i += 1; iterate; end
    if ch = "(" then depth += 1
    else if ch = ")" then depth -= 1
    else if depth = 0 then do
      if upper~substr(i,4) = " AS " then last = i
    end
    i += 1
  end
  return last

::method topLevelKeywordPos private
  use arg text, keyword, start = 1
  upper = text~translate; key = keyword~translate
  depth = 0; quote = ""; i = start
  do while i <= text~length - key~length + 1
    ch = text~substr(i,1)
    if quote \= "" then do
      if ch = quote then quote = ""
      i += 1; iterate
    end
    if ch = "'" | ch = '"' then do; quote = ch; i += 1; iterate; end
    if ch = "(" then depth += 1
    else if ch = ")" then depth -= 1
    else if depth = 0 then do
      if upper~substr(i,key~length) = key then return i
    end
    i += 1
  end
  return 0

::method splitTopLevelComma private
  use arg text
  out = .array~new; depth = 0; quote = ""; start = 1; i = 1
  do while i <= text~length
    ch = text~substr(i,1)
    if quote \= "" then do
      if ch = quote then quote = ""
      i += 1; iterate
    end
    if ch = "'" | ch = '"' then do; quote = ch; i += 1; iterate; end
    if ch = "(" then depth += 1
    else if ch = ")" then depth -= 1
    else if ch = "," & depth = 0 then do
      out~append(text~substr(start, i - start)~strip)
      start = i + 1
    end
    i += 1
  end
  out~append(text~substr(start)~strip)
  return out


/* ============================================================
 * v0.74 native SQLite 3 binary storage reader
 * ============================================================ */

/* SQLiteNativeReader - read-only SQLite 3 file-format reader for ooRexx.
 *
 * This is deliberately a storage reader, not a second SQL implementation.
 * It decodes SQLite database pages into schema records and ordinary rowid
 * table records. Callers (such as NoSQLServer) own relational projection,
 * predicates, joins, and governance above this layer.
 */

::class SQLiteNativeBlob public
::attribute bytes

::method init
  use strict arg bytes
  self~bytes = bytes

::method hex
  return c2x(self~bytes)

::method string
  return self~hex


::class SQLiteNativeColumn public
::attribute name
::attribute declaredType
::attribute notNull
::attribute primaryKey
::attribute rowidAlias
::attribute collation                      /* dev23: "", or the word behind COLLATE */
::attribute default                        /* dev23: as written, or .nil.  A CHECK is left to SQLite itself */

::method init
  use strict arg name, declaredType = "", notNull = .false, primaryKey = .false, rowidAlias = .false, collation = ""
  self~collation = collation; self~default = .nil
  self~name = name
  self~declaredType = declaredType
  self~notNull = notNull
  self~primaryKey = primaryKey
  self~rowidAlias = rowidAlias


::class SQLiteNativeTable public
::attribute name
::attribute rootPage
::attribute sql
::attribute columns
::attribute withoutRowid
::attribute indexes

::method init
  use strict arg name, rootPage, sql, columns, withoutRowid = .false
  self~indexes = .array~new
  self~name = name
  self~rootPage = rootPage
  self~sql = sql
  self~columns = columns
  self~withoutRowid = withoutRowid

::method columnNames
  out = .array~new
  do column over self~columns
    out~append(column~name)
  end
  return out


/* An index of a SQLite file (dev13). COLUMNS holds the names of its columns, as far as they are plain columns
   in rising order; an index with none is not used. */
::class SQLiteNativeIndex public
::attribute name get
::attribute rootPage get
::attribute sql get            /* .nil for one that SQLite made for PRIMARY KEY or UNIQUE */
::attribute columns
::attribute checked            /* .nil, or whether an index without a text was found to fit its columns */
::method init
  expose name rootPage sql columns checked
  use strict arg name, rootPage, sql
  columns = .array~new
  checked = .nil

/* A part of an index, in SQLite's own order: nothing (0), then numbers (1), then texts by their bytes (2),
   then blobs (3). The bounds belong to it. A bound of .nil is the whole of its kind. */
::class SQLiteIndexRange public
::attribute rtrim                          /* dev23: are the texts of the index in the order of COLLATE RTRIM? */
::method init
  expose lowKind low highKind high prefix
  use strict arg lowKind, low, highKind, high, prefix = .nil
  self~rtrim = .false
/* with a prefix, a text, this is a range of the second column where the first is that text */
::method width
  expose prefix
  return 1 + (prefix \== .nil)
/* where a key stands: -1 below, 0 inside, 1 above. KEY has a kind and a value for each column. */
::method place
  expose lowKind low highKind high prefix
  use strict arg key
  at = 1
  if prefix \== .nil then do
    if key[1] \= 2 then return sign(key[1] - 2)
    if key[2] << prefix then return -1
    if key[2] >> prefix then return 1
    at = 3
  end
  kind = key[at]
  value = key[at + 1]
  if kind < lowKind then return -1
  if kind > highKind then return 1
  if kind = lowKind & low \== .nil then if self~order(kind, value, low) < 0 then return -1
  if kind = highKind & high \== .nil then if self~order(kind, value, high) > 0 then return 1
  return 0
::method order private
  numeric digits 50
  use strict arg kind, value, bound
  if kind = 1 then return sign(value - bound)
  if self~rtrim & kind = 2 then do; value = value~strip("T", " "); bound = bound~strip("T", " "); end
  if value << bound then return -1
  return value >> bound

::class SQLiteNativeDatabase public
::attribute path
::attribute pageSize
::attribute reservedBytes
::attribute usableSize
::attribute textEncoding
::attribute pageCount

::method init
  expose fileSize schemaCache
  use strict arg path
  self~path = path~string
  size = stream(self~path, "c", "query size")
  if size == "" | \datatype(size, "W") | size < 100 then
    raise syntax 93.900 additional("Not a readable SQLite database file:" self~path)
  fileSize = size
  header = charin(self~path, 1, 100)
  if header~length \= 100 then
    raise syntax 93.900 additional("Short read while loading SQLite database header:" self~path)
  if header~substr(1, 16) \= "SQLite format 3" || "00"x then
    raise syntax 93.900 additional("SQLite 3 file header not found:" self~path)

  ps = c2d(header~substr(17, 2))
  if ps = 1 then ps = 65536
  if ps < 512 | ps > 65536 then
    raise syntax 93.900 additional("Invalid SQLite page size:" ps)
  -- Power-of-two validation without relying on bit operators.
  p = ps
  do while p > 1 & p // 2 = 0
    p = p % 2
  end
  if p \= 1 then raise syntax 93.900 additional("SQLite page size is not a power of two:" ps)
  if size // ps \= 0 then
    raise syntax 93.900 additional("SQLite file size is not an integral number of pages")

  self~pageSize = ps
  self~reservedBytes = c2d(header~substr(21, 1))
  self~usableSize = ps - self~reservedBytes
  if self~usableSize < 480 then raise syntax 93.900 additional("SQLite usable page size is too small")
  self~textEncoding = c2d(header~substr(57, 4))
  if self~textEncoding = 0 then self~textEncoding = 1
  if self~textEncoding < 1 | self~textEncoding > 3 then
    raise syntax 93.900 additional("Invalid SQLite text encoding:" self~textEncoding)
  self~pageCount = size % ps
  schemaCache = .nil

::method rawPage
  use strict arg pageNo
  if \datatype(pageNo, "W") | pageNo < 1 | pageNo > self~pageCount then
    raise syntax 93.900 additional("SQLite page number out of range:" pageNo)
  offset = (pageNo - 1) * self~pageSize + 1
  page = charin(self~path, offset, self~pageSize)
  if page~length \= self~pageSize then
    raise syntax 93.900 additional("Short read while loading SQLite page" pageNo)
  return page

::method schema
  expose schemaCache
  if schemaCache \== .nil then return schemaCache
  records = self~tableRecords(1)
  out = .array~new
  do record over records
    values = record["values"]
    if values~items < 5 then iterate
    type = values[1]
    name = values[2]
    tableName = values[3]
    rootPage = values[4]
    sql = values[5]
    if type == .nil | name == .nil then iterate
    if \type~string~caselessEquals("table") then iterate
    if name~string~startsWith("sqlite_") then iterate
    if sql == .nil then iterate
    parsed = self~parseCreateTable(name~string, rootPage, sql~string)
    out~append(parsed)
  end
  do record over records
    values = record["values"]
    if values~items < 5 then iterate
    if values[1] == .nil | values[2] == .nil then iterate
    if \values[1]~string~caselessEquals("index") then iterate
    do t over out
      if t~name~caselessEquals(values[3]~string) then t~indexes~append(.SQLiteNativeIndex~new(values[2]~string, values[4], values[5]))
    end
  end
  do t over out
    if t~indexes~items > 0 then self~nameIndexColumns(t)
  end
  schemaCache = out
  return schemaCache

::method table
  use strict arg name
  do t over self~schema
    if t~name~caselessEquals(name) then return t
  end
  return .nil

::method rows
  use strict arg tableName
  t = self~table(tableName)
  if t == .nil then raise syntax 93.900 additional("SQLite table not found:" tableName)
  if t~withoutRowid then raise syntax 93.900 additional("WITHOUT ROWID tables are not supported by the native reader:" t~name)
  rawRows = self~tableRecords(t~rootPage)
  out = .array~new
  do raw over rawRows
    decoded = raw["values"]
    rowid = raw["rowid"]
    row = .table~new
    do i = 1 to t~columns~items
      column = t~columns[i]
      if i <= decoded~items then value = decoded[i]
      else value = .nil
      if column~rowidAlias & value == .nil then value = rowid
      row[column~name] = value
    end
    out~append(row)
  end
  return out

::method rowCount
  use strict arg tableName
  return self~rows(tableName)~items

::method rowByRowid
  -- One row by its rowid, or .nil. Only one branch of the B-tree is read.
  use strict arg tableName, wanted
  if \.NoSQLIntegerSupport~isInteger(wanted) then return .nil
  found = self~rowsByRowids(tableName, .array~of(wanted))
  if found~items = 0 then return .nil
  return found[1]

/* The rows with these rowids, in the order asked; one that is not there is left out (dev13). Pages are kept
   for the length of the call, so rows that are near to each other cost little. */
::method rowsByRowids
  numeric digits 50
  use strict arg tableName, wantedRowids
  t = self~table(tableName)
  if t == .nil then raise syntax 93.900 additional("SQLite table not found:" tableName)
  if t~withoutRowid then raise syntax 93.900 additional("WITHOUT ROWID cannot seek by rowid")
  pages = .table~new
  out = .array~new
  do wanted over wantedRowids
    wanted = wanted + 0
    pageNo = t~rootPage
    do forever
      page = self~keptPage(pages, pageNo)
      header = 1 + 100 * (pageNo = 1)
      pageType = c2d(page~substr(header, 1))
      if pageType \= 5 & pageType \= 13 then raise syntax 93.900 additional("Unexpected SQLite b-tree page type:" pageType)
      cells = c2d(page~substr(header + 3, 2))
      i = self~firstRowidCell(page, header, pageType, cells, wanted)
      if pageType = 13 then do
        if i < cells then do
          cellOffset = c2d(page~substr(header + 8 + i * 2, 2)) + 1
          decoded = self~decodeTableLeafCell(page, cellOffset)
          if decoded["rowid"] = wanted then out~append(self~nativeRow(t, decoded))
        end
        leave
      end
      if i < cells then pageNo = c2d(page~substr(c2d(page~substr(header + 12 + i * 2, 2)) + 1, 4))
      else pageNo = c2d(page~substr(header + 8, 4))
    end
  end
  return out

::method nativeRow private
  use strict arg t, decoded
  values = decoded["values"]
  row = .table~new
  do c = 1 to t~columns~items
    col = t~columns[c]
    if c <= values~items then value = values[c]
    else value = .nil
    if col~rowidAlias & value == .nil then value = decoded["rowid"]
    row[col~name] = value
  end
  return row

::method keptPage private
  use strict arg pages, pageNo
  page = pages[pageNo]
  if page == .nil then do
    page = self~rawPage(pageNo)
    pages[pageNo] = page
  end
  return page

/* the first cell, from 0, of a table page whose rowid is not below the wanted one; the count if none */
::method firstRowidCell private
  numeric digits 50
  use strict arg page, header, pageType, cells, wanted
  base = header + 8
  if pageType = 5 then base = header + 12
  low = 0
  high = cells
  do while low < high
    middle = (low + high) % 2
    if self~cellRowid(page, base, pageType, middle) < wanted then low = middle + 1
    else high = middle
  end
  return low

::method cellRowid private
  use strict arg page, base, pageType, i
  at = c2d(page~substr(base + i * 2, 2)) + 1
  if pageType = 5 then at += 4
  else at += self~readVarint(page, at)[2]
  return self~signed64(self~readVarint(page, at)[1])

/* About how many rows a table has: the cells of one branch, down the middle. Exact for a table of one page. */
::method estimatedRows
  use strict arg t
  pageNo = t~rootPage
  estimate = 1
  do forever
    page = self~rawPage(pageNo)
    header = 1 + 100 * (pageNo = 1)
    pageType = c2d(page~substr(header, 1))
    cells = c2d(page~substr(header + 3, 2))
    if pageType = 13 then return estimate * cells
    if pageType \= 5 then raise syntax 93.900 additional("Unexpected SQLite b-tree page type:" pageType)
    estimate = estimate * (cells + 1)
    middle = cells % 2
    if middle < cells then pageNo = c2d(page~substr(c2d(page~substr(header + 12 + middle * 2, 2)) + 1, 4))
    else pageNo = c2d(page~substr(header + 8, 4))
  end

/* The rowids of a table from low to high; .nil is no bound. The answer is .nil when there are more than limit. */
::method rowidsBetween
  use strict arg t, low, high, limit = .nil
  out = .array~new
  if \self~walkRowids(t~rootPage, low, high, limit, out) then return .nil
  return out

::method walkRowids private
  numeric digits 50
  use strict arg pageNo, low, high, limit, out
  page = self~rawPage(pageNo)
  header = 1 + 100 * (pageNo = 1)
  pageType = c2d(page~substr(header, 1))
  if pageType \= 5 & pageType \= 13 then raise syntax 93.900 additional("Unexpected SQLite b-tree page type:" pageType)
  cells = c2d(page~substr(header + 3, 2))
  first = 0
  if low \== .nil then first = self~firstRowidCell(page, header, pageType, cells, low)
  base = header + 8
  if pageType = 5 then base = header + 12
  do i = first to cells - 1
    rowid = self~cellRowid(page, base, pageType, i)
    if pageType = 5 then do
      child = c2d(page~substr(c2d(page~substr(base + i * 2, 2)) + 1, 4))
      if \self~walkRowids(child, low, high, limit, out) then return .false
      if high \== .nil then if rowid >= high then return .true
      iterate
    end
    if high \== .nil then if rowid > high then return .true
    if limit \== .nil then if out~items >= limit then return .false
    out~append(rowid)
  end
  if pageType = 5 then return self~walkRowids(c2d(page~substr(header + 8, 4)), low, high, limit, out)
  return .true

/* The rowids an index holds inside a range, a SQLiteIndexRange. The answer is .nil when there are more than
   limit. */
::method indexRowids
  use strict arg index, range, limit = .nil
  out = .array~new
  if \self~walkIndex(index~rootPage, range, limit, out) then return .nil
  return out

/* A key of an index stands once: in a leaf, or between two children in a page above. */
::method walkIndex private
  use strict arg pageNo, range, limit, out
  page = self~rawPage(pageNo)
  header = 1 + 100 * (pageNo = 1)
  pageType = c2d(page~substr(header, 1))
  if pageType \= 2 & pageType \= 10 then raise syntax 93.900 additional("Expected SQLite index b-tree page at" pageNo "but found type" pageType)
  cells = c2d(page~substr(header + 3, 2))
  base = header + 8
  if pageType = 2 then base = header + 12
  first = 0
  high = cells
  do while first < high
    middle = (first + high) % 2
    if range~place(self~indexKey(page, base, pageType, middle, range~width)[1]) < 0 then first = middle + 1
    else high = middle
  end
  do i = first to cells - 1
    if pageType = 2 then do
      child = c2d(page~substr(c2d(page~substr(base + i * 2, 2)) + 1, 4))
      if \self~walkIndex(child, range, limit, out) then return .false
    end
    key = self~indexKey(page, base, pageType, i, range~width)
    if range~place(key[1]) > 0 then return .true
    if limit \== .nil then if out~items >= limit then return .false
    out~append(key[2])
  end
  if pageType = 2 then return self~walkIndex(c2d(page~substr(header + 8, 4)), range, limit, out)
  return .true

/* the first WIDTH columns of an index cell, a kind and a value each, and its rowid */
::method indexKey private
  numeric digits 20
  use strict arg page, base, pageType, i, width
  at = c2d(page~substr(base + i * 2, 2)) + 1
  if pageType = 2 then at += 4
  size = self~readVarint(page, at)
  at += size[2]
  size = size[1]
  u = self~usableSize
  local = size
  if size > ((u - 12) * 64 % 255) - 23 then do
    m = ((u - 12) * 32 % 255) - 23
    local = m + ((size - m) // (u - 4))
    if local > ((u - 12) * 64 % 255) - 23 then local = m
  end
  payload = page~substr(at, local)
  if size > local then do
    next = c2d(page~substr(at + local, 4))
    do while payload~length < size
      if next = 0 then raise syntax 93.900 additional("Broken SQLite overflow chain")
      over = self~rawPage(next)
      next = c2d(over~substr(1, 4))
      payload ||= over~substr(5, min(u - 4, size - payload~length))
    end
  end
  header = self~readVarint(payload, 1)
  at = 1 + header[2]
  body = header[1] + 1
  out = .array~new
  column = 0
  do while at < header[1] + 1
    serial = self~readVarint(payload, at)
    at += serial[2]
    serial = serial[1]
    column += 1
    last = at > header[1]
    if last | column <= width then do
      value = self~decodeSerial(payload, body, serial)
      body += value[2]
      value = value[1]
      select
        when last then nop
        when serial = 0 then out~append(0)
        when serial < 12 then out~append(1)
        when serial // 2 = 1 then out~append(2)
        otherwise do
          out~append(3)
          value = value~bytes
        end
      end
      if last then return .array~of(out, value)
      out[column * 2] = value
    end
    else if serial >= 12 then body += (serial - 12) % 2
    else body += word("0 1 2 3 4 6 8 8 0 0", serial + 1)
  end
  raise syntax 93.900 additional("SQLite index cell without a rowid")

/* Which columns each index of a table has. One that SQLite made itself has no text: these are numbered in the
   order of the PRIMARY KEY and UNIQUE clauses, and one that repeats the columns of another is not made. */
::method nameIndexColumns private
  use strict arg t
  if t~withoutRowid then return
  do c over t~columns; if wordPos(c~collation, "RTRIM BINARY") = 0 & c~collation \== "" then return; end      /* dev23: RTRIM is an order that this knows */
  if t~sql~upper~space~countStr("COLLATE") \= t~sql~upper~space~countStr("COLLATE RTRIM") + t~sql~upper~space~countStr("COLLATE BINARY") then return
  own = self~ownIndexLists(t)
  made = 0
  do index over t~indexes
    if index~sql == .nil then made += 1
  end
  do index over t~indexes
    if index~sql \== .nil then index~columns = self~indexColumns(index~sql~string)
    else do
      number = index~name~substr(index~name~lastPos("_") + 1)
      if own~items = made & datatype(number, "W") then if number > 0 & number <= made then index~columns = own[number]
    end
    /* a name that is not a column of the table is an expression, or something this cannot read */
    plain = .array~new
    do name over index~columns
      real = .nil
      do c over t~columns
        if c~name~caselessEquals(name) then real = c~name
      end
      if real == .nil then leave
      plain~append(real)
    end
    index~columns = plain
  end

::method ownIndexLists private
  use strict arg t
  out = .array~new
  seen = .set~new
  sql = t~sql
  openPos = sql~pos("(")
  body = sql~substr(openPos + 1, self~matchingCloseParen(sql, openPos) - openPos - 1)
  do part over self~splitTopLevelComma(body)
    item = self~sqlTrim(part)
    if item == "" then iterate
    if item~upper~startsWith("CONSTRAINT ") then item = self~afterConstraintName(item)
    upper = item~upper
    lists = .array~new
    select
      when upper~startsWith("PRIMARY KEY") | upper~startsWith("UNIQUE") then do
        p = item~pos("(")
        if p = 0 then iterate
        names = .array~new
        do key over self~splitTopLevelComma(item~substr(p + 1, self~matchingCloseParen(item, p) - p - 1))
          pair = self~consumeIdentifier(key)
          if pair[2]~strip \== "" & pair[2]~strip~upper \== "ASC" then names~append("")
          else names~append(pair[1])
        end
        lists~append(names)
      end
      when upper~startsWith("CHECK") | upper~startsWith("FOREIGN KEY") then iterate
      otherwise do
        name = self~consumeIdentifier(item)
        rest = name[2]~upper
        primary = rest~pos("PRIMARY KEY")
        unique = rest~pos("UNIQUE")
        one = .array~of(name[1])
        if primary > 0 & rest~space~pos("PRIMARY KEY DESC") > 0 then one = .array~of("")
        if primary > 0 | unique > 0 then lists~append(one)
      end
    end
    do names over lists
      text = names~makeString("L", "00"x)~upper
      if names~items = 1 then do c over t~columns
        if c~rowidAlias & c~name~caselessEquals(names[1]) then text = ""
      end
      if text == "" & names[1] \== "" then iterate
      if seen~hasIndex(text) then iterate
      seen~put(text)
      out~append(names)
    end
  end
  return out

::method indexColumns private
  use strict arg sql
  none = .array~new
  rest = self~sqlTrim(sql)
  do word over "CREATE UNIQUE INDEX"~subWords
    if rest~upper~startsWith(word) then rest = self~sqlTrim(rest~substr(word~length + 1))
    else if word \== "UNIQUE" then return none
  end
  rest = self~sqlTrim(self~consumeIdentifier(rest)[2])
  if \rest~upper~startsWith("ON") then return none
  rest = self~sqlTrim(self~consumeIdentifier(rest~substr(3))[2])
  if rest~left(1) \== "(" then return none
  p = self~matchingCloseParen(rest, 1)
  if p = 0 then return none
  if self~sqlTrim(rest~substr(p + 1)) \== "" then return none      /* WHERE: it does not have every row */
  out = .array~new
  do key over self~splitTopLevelComma(rest~substr(2, p - 2))
    pair = self~consumeIdentifier(key)
    order = self~sqlTrim(pair[2])~upper
    if order \== "" & order \== "ASC" then leave      /* DESC, COLLATE, a function */
    out~append(pair[1])
  end
  return out

/* Is the index what nameIndexColumns took it for? Its first key and its last must be in the rows they name. */
::method indexFits
  use strict arg t, index
  if index~checked \== .nil then return index~checked
  index~checked = .true
  do atEnd over .array~of(.false, .true)
    key = self~endKey(index, atEnd)
    if key == .nil then leave
    rows = self~rowsByRowids(t~name, .array~of(key[2]))
    if rows~items = 0 then index~checked = .false
    else do i = 1 to index~columns~items
      value = rows[1][index~columns[i]]
      if key[1][i * 2 - 1] = 0 then same = value == .nil
      else if value == .nil then same = .false
      else if key[1][i * 2 - 1] = 3 then same = value~string == c2x(key[1][i * 2])
      else same = value~string == key[1][i * 2]~string
      if \same then index~checked = .false
    end
  end
  return index~checked
::method endKey private
  use strict arg index, atEnd
  pageNo = index~rootPage
  do forever
    page = self~rawPage(pageNo)
    header = 1 + 100 * (pageNo = 1)
    pageType = c2d(page~substr(header, 1))
    cells = c2d(page~substr(header + 3, 2))
    if pageType = 10 then do
      if cells = 0 then return .nil
      return self~indexKey(page, header + 8, 10, atEnd * (cells - 1), index~columns~items)
    end
    if pageType \= 2 then raise syntax 93.900 additional("Expected SQLite index b-tree page at" pageNo "but found type" pageType)
    if atEnd then pageNo = c2d(page~substr(header + 8, 4))
    else pageNo = c2d(page~substr(c2d(page~substr(header + 12, 2)) + 1, 4))
  end

::method tableRecords
  use strict arg rootPage
  out = .array~new
  self~walkTableBtree(rootPage, out)
  return out

::method walkTableBtree private
  use strict arg pageNo, out
  page = self~rawPage(pageNo)
  header = 1
  if pageNo = 1 then header = 101
  pageType = c2d(page~substr(header, 1))
  if pageType \= 5 & pageType \= 13 then
    raise syntax 93.900 additional("Expected SQLite table b-tree page at" pageNo "but found type" pageType)
  cellCount = c2d(page~substr(header + 3, 2))
  if pageType = 13 then do
    ptrBase = header + 8
    do i = 0 to cellCount - 1
      cellOffset = c2d(page~substr(ptrBase + i * 2, 2)) + 1
      out~append(self~decodeTableLeafCell(page, cellOffset))
    end
    return
  end

  ptrBase = header + 12
  do i = 0 to cellCount - 1
    cellOffset = c2d(page~substr(ptrBase + i * 2, 2)) + 1
    child = c2d(page~substr(cellOffset, 4))
    self~walkTableBtree(child, out)
  end
  rightMost = c2d(page~substr(header + 8, 4))
  self~walkTableBtree(rightMost, out)

::method decodeTableLeafCell private
  use strict arg page, cellOffset
  payloadVar = self~readVarint(page, cellOffset)
  payloadSize = payloadVar[1]
  p = cellOffset + payloadVar[2]
  rowidVar = self~readVarint(page, p)
  rowid = self~signed64(rowidVar[1])
  p += rowidVar[2]

  local = self~tableLeafLocalPayload(payloadSize)
  payload = page~substr(p, local)
  if payloadSize > local then do
    overflowPage = c2d(page~substr(p + local, 4))
    remaining = payloadSize - local
    do while remaining > 0
      if overflowPage = 0 then raise syntax 93.900 additional("Broken SQLite overflow chain")
      over = self~rawPage(overflowPage)
      nextPage = c2d(over~substr(1, 4))
      take = self~usableSize - 4
      if take > remaining then take = remaining
      payload ||= over~substr(5, take)
      remaining -= take
      overflowPage = nextPage
    end
  end
  if payload~length \= payloadSize then raise syntax 93.900 additional("SQLite cell payload length mismatch")

  cell = .table~new
  cell["rowid"] = rowid
  cell["values"] = self~decodeRecord(payload)
  return cell

::method tableLeafLocalPayload private
  use strict arg payloadSize
  u = self~usableSize
  x = u - 35
  if payloadSize <= x then return payloadSize
  m = ((u - 12) * 32 % 255) - 23
  k = m + ((payloadSize - m) // (u - 4))
  if k <= x then return k
  return m

::method decodeRecord
  use strict arg payload
  if payload~length = 0 then return .array~new
  headerVar = self~readVarint(payload, 1)
  headerSize = headerVar[1]
  if headerSize < headerVar[2] | headerSize > payload~length then
    raise syntax 93.900 additional("Invalid SQLite record header size")
  headerPos = 1 + headerVar[2]
  bodyPos = headerSize + 1
  serials = .array~new
  do while headerPos <= headerSize
    serialVar = self~readVarint(payload, headerPos)
    serials~append(serialVar[1])
    headerPos += serialVar[2]
  end
  out = .array~new
  do serial over serials
    decoded = self~decodeSerial(payload, bodyPos, serial)
    out~append(decoded[1])
    bodyPos += decoded[2]
  end
  if bodyPos - 1 > payload~length then raise syntax 93.900 additional("SQLite record body overruns payload")
  return out

::method decodeSerial private
  numeric digits 50
  use strict arg payload, bodyPos, serial
  pair = .array~new(2)
  select
    when serial = 0 then do; pair[1] = .nil; pair[2] = 0; end
    when serial = 1 then do; pair[1] = c2d(payload~substr(bodyPos, 1), 1); pair[2] = 1; end
    when serial = 2 then do; pair[1] = c2d(payload~substr(bodyPos, 2), 2); pair[2] = 2; end
    when serial = 3 then do; pair[1] = c2d(payload~substr(bodyPos, 3), 3); pair[2] = 3; end
    when serial = 4 then do; pair[1] = c2d(payload~substr(bodyPos, 4), 4); pair[2] = 4; end
    when serial = 5 then do; pair[1] = c2d(payload~substr(bodyPos, 6), 6); pair[2] = 6; end
    when serial = 6 then do; pair[1] = c2d(payload~substr(bodyPos, 8), 8); pair[2] = 8; end
    when serial = 7 then do; pair[1] = self~decodeFloat64(payload~substr(bodyPos, 8)); pair[2] = 8; end
    when serial = 8 then do; pair[1] = 0; pair[2] = 0; end
    when serial = 9 then do; pair[1] = 1; pair[2] = 0; end
    when serial = 10 | serial = 11 then raise syntax 93.900 additional("Reserved SQLite serial type encountered:" serial)
    otherwise do
      if serial < 12 then raise syntax 93.900 additional("Invalid SQLite serial type:" serial)
      if serial // 2 = 0 then do
        n = (serial - 12) % 2
        pair[1] = .SQLiteNativeBlob~new(payload~substr(bodyPos, n))
        pair[2] = n
      end
      else do
        n = (serial - 13) % 2
        pair[1] = self~decodeText(payload~substr(bodyPos, n))
        pair[2] = n
      end
    end
  end
  return pair

::method decodeText private
  use strict arg bytes
  select
    when self~textEncoding = 1 then return bytes
    when self~textEncoding = 2 then raise syntax 93.900 additional("SQLite UTF-16le text encoding is not yet supported by the native reader")
    when self~textEncoding = 3 then raise syntax 93.900 additional("SQLite UTF-16be text encoding is not yet supported by the native reader")
    otherwise raise syntax 93.900 additional("Unknown SQLite text encoding")
  end

::method decodeFloat64 private
  numeric digits 40
  use strict arg bytes
  if bytes~length \= 8 then raise syntax 93.900 additional("SQLite REAL requires 8 bytes")
  bits = c2d(bytes)
  sign = 1
  if bits >= 2 ** 63 then do
    sign = -1
    bits -= 2 ** 63
  end
  exponent = bits % (2 ** 52)
  fraction = bits // (2 ** 52)
  if exponent = 2047 then raise syntax 93.900 additional("SQLite REAL NaN/Infinity is not supported")
  if exponent = 0 then do
    if fraction = 0 then return 0 * sign
    value = (fraction / (2 ** 52)) * (2 ** -1022)
  end
  else value = (1 + fraction / (2 ** 52)) * (2 ** (exponent - 1023))
  return sign * value

::method readVarint private
  numeric digits 50
  use strict arg bytes, offset
  value = 0
  do i = 0 to 7
    if offset + i > bytes~length then raise syntax 93.900 additional("Truncated SQLite varint")
    b = c2d(bytes~substr(offset + i, 1))
    value = value * 128 + (b // 128)
    if b < 128 then return .array~of(value, i + 1)
  end
  if offset + 8 > bytes~length then raise syntax 93.900 additional("Truncated 9-byte SQLite varint")
  b = c2d(bytes~substr(offset + 8, 1))
  value = value * 256 + b
  return .array~of(value, 9)

::method signed64 private
  numeric digits 50
  use strict arg value
  if value >= 2 ** 63 then return value - 2 ** 64
  return value

::method parseCreateTable private
  use strict arg name, rootPage, sql
  upper = sql~translate
  withoutRowid = upper~pos("WITHOUT ROWID") > 0
  openPos = sql~pos("(")
  if openPos = 0 then raise syntax 93.900 additional("Cannot parse SQLite CREATE TABLE for" name)
  closePos = self~matchingCloseParen(sql, openPos)
  if closePos = 0 then raise syntax 93.900 additional("Unbalanced SQLite CREATE TABLE for" name)
  body = sql~substr(openPos + 1, closePos - openPos - 1)
  parts = self~splitTopLevelComma(body)
  columns = .array~new
  tablePk = .table~new

  -- First collect table-level PRIMARY KEY declarations.
  do part over parts
    item = self~sqlTrim(part)
    itemUpper = item~translate
    if itemUpper~startsWith("CONSTRAINT ") then do
      rest = self~afterConstraintName(item)
      if rest \= "" then itemUpper = rest~translate
      else iterate
      item = rest
    end
    if itemUpper~startsWith("PRIMARY KEY") then do
      p1 = item~pos("(")
      if p1 > 0 then do
        p2 = self~matchingCloseParen(item, p1)
        if p2 > p1 then do
          keys = self~splitTopLevelComma(item~substr(p1 + 1, p2 - p1 - 1))
          do key over keys
            keyName = self~identifierOnly(key~strip)
            if keyName \= "" then tablePk[keyName~translate] = .true
          end
        end
      end
    end
  end

  do part over parts
    item = self~sqlTrim(part)
    if item = "" then iterate
    itemUpper = item~translate
    if itemUpper~startsWith("CONSTRAINT ") | itemUpper~startsWith("PRIMARY KEY") |,
       itemUpper~startsWith("UNIQUE") | itemUpper~startsWith("CHECK") | itemUpper~startsWith("FOREIGN KEY") then iterate

    ident = self~consumeIdentifier(item)
    columnName = ident[1]
    rest = ident[2]~strip
    if columnName = "" then iterate
    declaredType = self~consumeDeclaredType(rest)
    constraints = rest~substr(declaredType[2])~strip
    typeName = declaredType[1]
    cUpper = constraints~translate
    isPk = cUpper~pos("PRIMARY KEY") > 0 | tablePk~hasIndex(columnName~translate)
    notNull = cUpper~pos("NOT NULL") > 0
    /* Only the one column of an INTEGER PRIMARY KEY is the rowid. One of two is not (dev13): it was looked up
       as if it were, and its rows were not found. Nor is one written with DESC. */
    rowidAlias = isPk & typeName~strip~translate = "INTEGER" & \withoutRowid & tablePk~items < 2 & cUpper~space~pos("PRIMARY KEY DESC") = 0
    columns~append(.SQLiteNativeColumn~new(columnName, typeName, notNull, isPk, rowidAlias, word(substr(" " || cUpper, pos(" COLLATE ", " " || cUpper || " COLLATE ") + 9), 1)~strip("B", '"')))
    if (" " || cUpper)~pos(" DEFAULT") > 0 then do; c = columns[columns~items]; c~default = .NoSQLServerSQL~new(.nil)~columnModifiers(constraints~translate(" ", "090A0D"x))["default"]; end
  end
  return .SQLiteNativeTable~new(name, rootPage, sql, columns, withoutRowid)

::method matchingCloseParen private
  use strict arg text, openPos
  depth = 0
  quote = ""
  bracket = .false
  i = openPos
  do while i <= text~length
    ch = text~substr(i, 1)
    if bracket then do
      if ch = "]" then bracket = .false
      i += 1
      iterate
    end
    if quote \= "" then do
      if ch = quote then do
        if i < text~length & text~substr(i + 1, 1) = quote then i += 2
        else do; quote = ""; i += 1; end
      end
      else i += 1
      iterate
    end
    if ch = "[" then do; bracket = .true; i += 1; iterate; end
    if ch = '"' | ch = "'" | ch = "`" then do; quote = ch; i += 1; iterate; end
    if ch = "(" then depth += 1
    else if ch = ")" then do
      depth -= 1
      if depth = 0 then return i
    end
    i += 1
  end
  return 0

::method splitTopLevelComma private
  use strict arg text
  out = .array~new
  depth = 0
  quote = ""
  bracket = .false
  start = 1
  i = 1
  do while i <= text~length
    ch = text~substr(i, 1)
    if bracket then do
      if ch = "]" then bracket = .false
      i += 1
      iterate
    end
    if quote \= "" then do
      if ch = quote then do
        if i < text~length & text~substr(i + 1, 1) = quote then i += 2
        else do; quote = ""; i += 1; end
      end
      else i += 1
      iterate
    end
    if ch = "[" then do; bracket = .true; i += 1; iterate; end
    if ch = '"' | ch = "'" | ch = "`" then do; quote = ch; i += 1; iterate; end
    if ch = "(" then depth += 1
    else if ch = ")" then depth -= 1
    else if ch = "," & depth = 0 then do
      out~append(text~substr(start, i - start)~strip)
      start = i + 1
    end
    i += 1
  end
  out~append(text~substr(start)~strip)
  return out

::method sqlTrim private
  use strict arg text
  ws = " " || "09"x || "0a"x || "0d"x
  do while text~length > 0 & ws~pos(text~left(1)) > 0
    text = text~substr(2)
  end
  do while text~length > 0 & ws~pos(text~right(1)) > 0
    text = text~left(text~length - 1)
  end
  return text

::method consumeIdentifier private
  use strict arg text
  text = self~sqlTrim(text)
  if text = "" then return .array~of("", "")
  first = text~left(1)
  if first = '"' | first = "`" then do
    i = 2
    value = ""
    do while i <= text~length
      ch = text~substr(i, 1)
      if ch = first then do
        if i < text~length & text~substr(i + 1, 1) = first then do
          value ||= first
          i += 2
          iterate
        end
        return .array~of(value, text~substr(i + 1))
      end
      value ||= ch
      i += 1
    end
    raise syntax 93.900 additional("Unterminated quoted SQLite identifier")
  end
  if first = "[" then do
    close = text~pos("]", 2)
    if close = 0 then raise syntax 93.900 additional("Unterminated bracketed SQLite identifier")
    return .array~of(text~substr(2, close - 2), text~substr(close + 1))
  end
  p = text~verify("ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789_$", "N")
  if p = 0 then return .array~of(text, "")
  if p = 1 then return .array~of("", text)
  return .array~of(text~left(p - 1), text~substr(p))

::method identifierOnly private
  use strict arg text
  parsed = self~consumeIdentifier(text)
  return parsed[1]

::method consumeDeclaredType private
  use strict arg rest
  if rest = "" then return .array~of("", 1)
  upper = rest~translate
  keywords = .array~of(" CONSTRAINT ", " PRIMARY ", " NOT ", " UNIQUE ", " CHECK ", " DEFAULT ", " COLLATE ", " REFERENCES ", " GENERATED ", " AS ")
  best = 0
  do key over keywords
    p = upper~pos(key)
    if p > 0 & (best = 0 | p < best) then best = p
  end
  -- Constraints may begin immediately, with no declared type.
  starts = .array~of("CONSTRAINT ", "PRIMARY ", "NOT ", "UNIQUE", "CHECK", "DEFAULT ", "COLLATE ", "REFERENCES ", "GENERATED ", "AS ")
  do key over starts
    if upper~startsWith(key) then return .array~of("", 1)
  end
  if best = 0 then return .array~of(rest~strip, rest~length + 1)
  return .array~of(rest~left(best - 1)~strip, best)

::method afterConstraintName private
  use strict arg item
  rest = self~sqlTrim(item~substr(12))
  parsed = self~consumeIdentifier(rest)
  if parsed[1] = "" then return ""
  return self~sqlTrim(parsed[2])

/* ==================================================================================================================
   v0.94-dev22: queries read as a tree.
   Architecture: Tom Dyer.  Code: Claude (Opus 5.6).

   The methods above read a SELECT by looking for its words and have one way for each shape.  Where two shapes meet
   they refuse the query or, worse, answer it wrongly.  The classes below read the whole SELECT as SQL defines it:
   a scanner, a parser, names that are looked up in the query where they stand and then in the queries around it, and
   an evaluation with values of three kinds of truth.  Values are compared by the same rules as above (DatabaseColumn~
   compare, NoSQLUnicodeSupport, the blanks of CHAR, caseless columns), and the same functions are called.

   Who asks it: NoSQLServerSQL~executeSelect.  First, for the shapes that were answered wrongly (see generalFirst);
   and for everything that the methods above refuse.  What this one cannot do either is refused as before.

   Not here: windows (the methods above have them), GROUPING SETS, ROLLUP, CUBE, NATURAL JOIN, CORRESPONDING, LATERAL.
   ================================================================================================================== */
::class SQLGeneralQuery public
::attribute sql get
::attribute engine get
::attribute source get
::attribute scanned
::attribute bound                            /* the tree that nameFault has read, or .nil */
::attribute textSums                         /* MIN or MAX of a column of texts */
::attribute related                          /* does a query within it read the row of a query around it? */
::attribute caseless get                     /* are all texts compared without regard to case, and without the blanks at their end? */
::attribute padded get
::method init
  expose sql engine scanned caseless padded tables
  use strict arg sql, engine
  self~related = .false; self~textSums = .false; self~bound = .nil; scanned = 0; caseless = sql~caselessTexts == .true; padded = sql~enforceLengths == .true; tables = .array~new

/* text -> DatabaseResult, or a syntax condition 93.900 with (message, "UNSUPPORTED" or "WRONG") */
::method answer
  expose sql engine scanned
  use strict arg text
  tree = self~read(text); tree~bind(.nil, self)
  return self~resultOf(tree)

::method resultOf
  expose scanned
  use strict arg tree
  rows = tree~run(.nil); names = tree~outputNames
  rs = .DatabaseResult~new(.DatabaseOperationType~SELECT); out = .array~new(max(1, rows~items)); n = names~items
  do r over rows
    values = .table~new
    do i = 1 to n; values[names[i]] = r[i]; end
    out~append(.DatabaseRow~new(values))
  end
  rs~columnNames = names; rs~rows = out; rs~affectedRows = out~items; rs~rowsScanned = scanned; rs~accessPath = tree~path
  return rs

/* Only the names are looked up: a message, or "" when every name is known or when the text is not for this class */
::method nameFault
  use strict arg text
  signal on syntax
  tree = self~read(text); tree~bind(.nil, self); self~bound = tree
  return ""
syntax:
  a = condition("O")~additional
  if a == .nil then return ""
  if \a~isA(.Array) then return ""
  if a~items < 3 then return ""
  if a[2] \== "WRONG" | a[3] \== "NAME" then return ""
  return a[1]

::method read
  expose source
  use strict arg text
  source = text; self~scan(text)
  tree = self~parseStatement
  if self~kind \== "E" then self~unexpected
  return tree

/* UPDATE t [a] SET b = value, (c, d) = (SELECT ...) [WHERE ...] -> what the engine asks for each row */
::method conditionOf                         /* the condition of a CHECK */
  expose source
  use strict arg text
  source = text; self~scan(text); node = self~parseCondition; if self~kind \== "E" then self~unexpected; return node
::method updatePlan
  expose source at
  use strict arg text
  source = text; self~scan(text); self~needWord("UPDATE"); u = .SQLGeneralUpdate~new(self, self~target); self~needWord("SET")
  do until \self~takeSign(",")
    if self~takeSign("(") then names = self~nameList; else do; if self~kind \== "W" then self~unexpected; names = .array~of(self~next); end
    self~needSign("="); if wordPos(self~word, "DEFAULT") > 0 then self~unsupported("DEFAULT is not read here")
    if names~items > 1 then do; self~needSign("("); if self~word == "SELECT" then v = .SQLGeneralRowQuery~new(self~parseQuery); else do; v = .array~new; do until \self~takeSign(","); v~append(self~parseValue); end; end; self~needSign(")"); end
    else v = self~parseValue
    u~set(names, v)
  end
  if self~takeWord("WHERE") then u~where(self~parseCondition); if self~kind \== "E" then self~unexpected
  self~readNow; return u
::method deletePlan
  expose source
  use strict arg text
  source = text; self~scan(text); self~needWord("DELETE"); self~needWord("FROM"); u = .SQLGeneralUpdate~new(self, self~target); if self~takeWord("WHERE") then u~where(self~parseCondition); if self~kind \== "E" then self~unexpected
  self~readNow; return u
::method target private
  if self~kind \== "W" then self~unexpected; t = self~next; a = ""; if self~takeWord("AS") then a = self~next; else if self~kind == "W" then if wordPos(self~word, self~RESERVED) = 0 then a = self~next; return .array~of(t, a)
::method reading                             /* a table that is read: before the first change, for UPDATE and DELETE */
  expose tables
  use strict arg source
  tables~append(source)
::method readNow private                     /* so a subquery sees the rows as they were before the statement */
  expose tables
  do t over tables; ignore = t~rowsNow(.nil); end

::method table                               /* name -> DatabaseTable, or refused */
  expose engine
  use strict arg name
  t = engine~table(name)
  if t == .nil then self~unsupported("Table not found:" name)
  if \t~hasMethod("DEFINITION") then self~unsupported("The table" name "has no definition")
  return t

::method unsupported class
  use strict arg message
  raise syntax 93.900 array(message, "UNSUPPORTED")
::method wrong class
  use strict arg message, what = ""
  raise syntax 93.900 array(message, "WRONG", what)
::method unsupported
  use strict arg message
  raise syntax 93.900 array(message, "UNSUPPORTED")
::method wrong
  use strict arg message, what = ""
  raise syntax 93.900 array(message, "WRONG", what)

/* ---- the scanner: kinds W a word, N a number, S a text, O a sign, E the end ---- */
::method scan private
  expose kinds texts uppers froms tos at
  use strict arg text
  kinds = .array~new; texts = .array~new; uppers = .array~new; froms = .array~new; tos = .array~new; at = 1
  n = text~length; i = 1; stops = " ()=<>!|+-*/,;%^&~?'" || '"' || "090A0D"x
  do while i <= n
    c = text~subChar(i)
    if c == " " | c == "09"x | c == "0A"x | c == "0D"x then do; i += 1; iterate; end
    if c == "'" | c == '"' then do
      e = i + 1
      do forever
        e = text~pos(c, e); if e = 0 then self~unsupported("Unterminated quoted text")
        if e < n then if text~subChar(e + 1) == c then do; e += 2; iterate; end
        leave
      end
      self~token("S", text~substr(i + 1, e - i - 1)~changeStr(c || c, c), i, e); i = e + 1; iterate
    end
    if pos(c, "0123456789") > 0 | (c == "." & i < n & pos(text~substr(min(i + 1, n), 1), "0123456789") > 0) then do
      e = text~verify("0123456789.", "N", i); if e = 0 then e = n + 1
      if e <= n then if pos(text~subChar(e), "Ee") > 0 then do
        x = e + 1; if x <= n then if pos(text~subChar(x), "+-") > 0 then x += 1
        if x <= n then if pos(text~subChar(x), "0123456789") > 0 then do; e = text~verify("0123456789", "N", x); if e = 0 then e = n + 1; end
      end
      w = text~substr(i, e - i); if \datatype(w, "N") then self~unsupported("Not a number:" w)
      self~token("N", w, i, e - 1); i = e; iterate
    end
    if pos(c, stops) = 0 then do
      e = text~verify(stops, "M", i); if e = 0 then e = n + 1
      self~token("W", text~substr(i, e - i), i, e - 1); i = e; iterate
    end
    two = text~substr(i, 2)
    if two == "<>" | two == "<=" | two == ">=" | two == "!=" | two == "||" then do; self~token("O", two, i, i + 1); i += 2; iterate; end
    if pos(c, "()=<>+-*/,") = 0 then self~unsupported("Unexpected character in a query:" c)
    self~token("O", c, i, i); i += 1
  end
  self~token("E", "", n + 1, n)
::method token private
  expose kinds texts uppers froms tos
  use strict arg kind, text, from, to
  kinds~append(kind); texts~append(text); froms~append(from); tos~append(to)
  if kind == "W" then uppers~append(text~upper); else uppers~append(text)

::method kind private
  expose kinds at
  return kinds[at]
::method word private                        /* the word that stands here, in capitals, or "" */
  expose kinds uppers at
  use strict arg ahead = 0
  p = min(at + ahead, kinds~items); if kinds[p] == "W" then return uppers[p]; return ""
::method sign private
  expose kinds texts at
  use strict arg ahead = 0
  p = min(at + ahead, kinds~items); if kinds[p] == "O" then return texts[p]; return ""
::method next private
  expose at texts
  at += 1; return texts[at - 1]
::method takeWord private
  expose at
  use strict arg w
  if self~word \== w then return .false; at += 1; return .true
::method takeSign private
  expose at
  use strict arg s
  if self~sign \== s then return .false; at += 1; return .true
::method needWord private
  use strict arg w
  if \self~takeWord(w) then self~unsupported("Expected" w "and not" self~here)
::method needSign private
  use strict arg s
  if \self~takeSign(s) then self~unsupported("Expected" s "and not" self~here)
::method here private
  expose texts kinds at
  if kinds[at] == "E" then return "the end"; return texts[at]
::method unexpected private
  self~unsupported("Unexpected in a query:" self~here)
::method written private                     /* the text from one token up to the one before this */
  expose source froms tos at
  use strict arg first
  return source~substr(froms[first], tos[at - 1] - froms[first] + 1)

/* ---- statements ---- */
::constant RESERVED "SELECT FROM WHERE GROUP ORDER HAVING UNION EXCEPT INTERSECT JOIN INNER LEFT RIGHT FULL OUTER CROSS NATURAL ON USING LIMIT OFFSET FETCH AND OR NOT AS WHEN THEN ELSE END IS IN LIKE BETWEEN ASC DESC NULLS FOR WITH CASE DISTINCT ALL ANY SOME EXISTS BY SET VALUES WINDOW OVER FILTER LATERAL TABLE CORRESPONDING ROWS ONLY ESCAPE"

::method parseStatement private
  expose at
  ctes = .nil
  if self~takeWord("WITH") then do
    if self~word == "RECURSIVE" then self~unsupported("WITH RECURSIVE is not read here")
    ctes = .array~new
    do until \self~takeSign(",")
      if self~kind \== "W" then self~unexpected
      name = self~next; names = .nil; if self~takeSign("(") then names = self~nameList
      self~needWord("AS"); self~needSign("("); q = self~parseQuery; self~needSign(")"); ctes~append(.array~of(name, q, names))
    end
  end
  q = self~parseQuery; if ctes \== .nil then q~ctes = ctes; return q

::method nameList private                    /* A, B) */
  l = .array~new
  do until \self~takeSign(","); if self~kind \== "W" then self~unexpected; l~append(self~next); end
  self~needSign(")"); return l

::method parseQuery private                  /* terms with UNION and EXCEPT, then ORDER BY and the limits */
  expose at
  left = self~parseIntersect
  do forever
    op = self~word; if op \== "UNION" & op \== "EXCEPT" then leave
    at += 1; all = self~setQuantifier; left = .SQLGeneralSet~new(op, all, left, self~parseIntersect)
  end
  self~parseTail(left); return left
::method parseIntersect private
  left = self~parseQueryTerm
  do while self~takeWord("INTERSECT"); all = self~setQuantifier; left = .SQLGeneralSet~new("INTERSECT", all, left, self~parseQueryTerm); end
  return left
::method setQuantifier private
  if self~word == "CORRESPONDING" then self~unsupported("CORRESPONDING is not read here")
  if self~takeWord("ALL") then return .true; ignore = self~takeWord("DISTINCT"); return .false
::method parseQueryTerm private
  if self~takeSign("(") then do; q = self~parseQuery; self~needSign(")"); return q; end
  return self~parseSelect

::method parseTail private                   /* ORDER BY, LIMIT, OFFSET, FETCH */
  use strict arg q
  if self~word == "ORDER" then q~order = self~parseOrder
  do forever
    select case self~word
      when "LIMIT" then do; ignore = self~next; q~limit = self~wholeNumber; if self~takeSign(",") then do; q~offset = q~limit; q~limit = self~wholeNumber; end; end
      when "OFFSET" then do; ignore = self~next; q~offset = self~wholeNumber; if \self~takeWord("ROWS") then ignore = self~takeWord("ROW"); end
      when "FETCH" then do
        ignore = self~next; if \self~takeWord("FIRST") then self~needWord("NEXT"); q~limit = 1; if self~kind == "N" then q~limit = self~wholeNumber
        if \self~takeWord("ROWS") then self~needWord("ROW"); if self~takeWord("WITH") then do; self~needWord("TIES"); q~ties = .true; end; else self~needWord("ONLY")
      end
      otherwise return
    end
  end
::method wholeNumber private
  if self~kind \== "N" then self~unexpected; n = self~next; if \datatype(n, "W") then self~wrong("A number of rows must be a whole number:" n); return n + 0

::method parseSelect private
  expose at
  self~needWord("SELECT"); q = .SQLGeneralSelect~new; if self~takeWord("DISTINCT") then q~distinct = .true; else ignore = self~takeWord("ALL")
  do until \self~takeSign(",")
    first = at
    if self~takeSign("*") then do; q~items~append(.array~of("*", "", "*")); iterate; end
    if self~kind == "W" & self~sign(1) == "*" then if self~word~right(1) == "." then do; w = self~next; ignore = self~next; q~items~append(.array~of("*", w~left(w~length - 1), w"*")); iterate; end
    v = self~parseValue; name = self~written(first); alias = ""
    if self~takeWord("AS") then do; if self~kind \== "W" & self~kind \== "S" then self~unexpected; alias = self~next; end
    else if self~kind == "W" then if wordPos(self~word, self~RESERVED) = 0 then alias = self~next
    q~items~append(.array~of(v, alias, name))
  end
  if self~takeWord("FROM") then do
    join = "FIRST"
    do forever
      q~sources~append(self~parseSource(join))
      if self~takeSign(",") then do; join = "COMMA"; iterate; end
      do forever
        select case self~word
          when "JOIN" then do; ignore = self~next; join = "INNER"; end
          when "INNER" then do; ignore = self~next; self~needWord("JOIN"); join = "INNER"; end
          when "CROSS" then do; ignore = self~next; self~needWord("JOIN"); join = "CROSS"; end
          when "LEFT", "RIGHT", "FULL" then do; join = self~next~upper; ignore = self~takeWord("OUTER"); self~needWord("JOIN"); end
          when "NATURAL" then self~unsupported("NATURAL JOIN is not read here")
          otherwise do; join = ""; leave; end
        end
        s = self~parseSource(join)
        if join \== "CROSS" then do
          if self~takeWord("USING") then do; self~needSign("("); s~shared = self~nameList; end
          else if self~takeWord("ON") then s~on = self~parseCondition
          else self~unsupported("JOIN without ON")
        end
        q~sources~append(s)
      end
      if join == "" then if self~takeSign(",") then do; join = "COMMA"; iterate; end
      leave
    end
  end
  if self~takeWord("WHERE") then q~where = self~parseCondition
  if self~takeWord("GROUP") then do
    self~needWord("BY"); if wordPos(self~word, "GROUPING ROLLUP CUBE") > 0 then self~unsupported("GROUPING SETS, ROLLUP and CUBE are not read here")
    do until \self~takeSign(","); q~groups~append(self~parseValue); end
  end
  if self~takeWord("HAVING") then q~having = self~parseCondition
  return q

::method parseSource private
  expose at
  use strict arg join
  s = .SQLGeneralSource~new(join)
  if self~takeSign("(") then do
    if self~word \== "SELECT" & self~sign \== "(" then self~unsupported("A table list in parentheses is not read here")
    s~query = self~parseQuery; self~needSign(")")
  end
  else do
    if self~kind \== "W" then self~unexpected
    if wordPos(self~word, self~RESERVED) > 0 then self~unexpected
    s~table = self~next; if self~sign == "(" then self~unsupported("A function as a table is not read here")
  end
  if self~takeWord("AS") then do; if self~kind \== "W" then self~unexpected; s~alias = self~next; end
  else if self~kind == "W" then if wordPos(self~word, self~RESERVED) = 0 then s~alias = self~next
  if s~alias \== "" & self~sign == "(" & s~query \== .nil then do; ignore = self~next; s~names = self~nameList; end
  return s

/* ---- conditions and values ---- */
::method parseCondition private
  c = self~parseOr; if \c~isCondition then self~unsupported("A condition is expected"); return c
::method parseValue private
  v = self~parseOr; if v~isCondition then self~unsupported("A condition cannot stand for a value"); return v
::method parseOr private
  l = self~parseAnd; do while self~takeWord("OR"); l = .SQLGeneralLogic~new("OR", l, self~parseAnd); end; return l
::method parseAnd private
  l = self~parseNot; do while self~takeWord("AND"); l = .SQLGeneralLogic~new("AND", l, self~parseNot); end; return l
::method parseNot private
  if self~takeWord("NOT") then return .SQLGeneralNot~new(self~parseNot); return self~parsePredicate
::method parsePredicate private
  expose at
  if self~word == "EXISTS" & self~sign(1) == "(" then do; at += 2; q = self~parseQuery; self~needSign(")"); return .SQLGeneralExists~new(q); end
  l = self~parseConcat; if l~isCondition then return l
  do forever
    s = self~sign
    if s \== "" then if wordPos(s, "= <> != < <= > >=") > 0 then do
      at += 1; if s == "!=" then s = "<>"
      if wordPos(self~word, "ANY SOME ALL") > 0 & self~sign(1) == "(" then do
        all = self~word == "ALL"; at += 2; if self~word \== "SELECT" & self~sign \== "(" then self~unexpected; q = self~parseQuery; self~needSign(")"); return .SQLGeneralQuantified~new(l, s, all, q)
      end
      r = self~parseConcat; if r~isCondition then self~unsupported("A condition cannot be compared"); return .SQLGeneralCompare~new(l, s, r)
    end
    w = self~word; if w == "" then return l
    if w == "IS" then do; at += 1; not = self~takeWord("NOT"); self~needWord("NULL"); return .SQLGeneralIsNull~new(l, not); end
    not = .false; if w == "NOT" then do; if wordPos(self~word(1), "IN LIKE BETWEEN") = 0 then return l; at += 1; not = .true; w = self~word; end
    select case w
      when "LIKE" then do; at += 1; p = self~parseConcat; e = .nil; if self~takeWord("ESCAPE") then e = self~parseConcat; c = .SQLGeneralLike~new(l, p, e); end
      when "BETWEEN" then do; at += 1; a = self~parseConcat; self~needWord("AND"); b = self~parseConcat; c = .SQLGeneralLogic~new("AND", .SQLGeneralCompare~new(l, ">=", a), .SQLGeneralCompare~new(l, "<=", b)); end
      when "IN" then do
        at += 1; self~needSign("(")
        if self~word == "SELECT" | (self~sign == "(" & self~queryAhead) then do; q = self~parseQuery; self~needSign(")"); c = .SQLGeneralInQuery~new(l, q); end
        else do; items = .array~new; do until \self~takeSign(","); items~append(self~parseConcat); end; self~needSign(")"); c = .SQLGeneralIn~new(l, items); end
      end
      otherwise return l
    end
    if not then return .SQLGeneralNot~new(c); return c
  end
::method queryAhead private                  /* does a query begin behind the parentheses that open here? */
  i = 0; do while self~sign(i) == "("; i += 1; end; return self~word(i) == "SELECT"

::method parseConcat private
  l = self~parseSum; do while self~takeSign("||"); l = .SQLGeneralArithmetic~new("||", l, self~parseSum); end; return l
::method parseSum private
  expose at
  l = self~parseTerm
  do while self~sign == "+" | self~sign == "-"; s = self~next; l = .SQLGeneralArithmetic~new(s, l, self~parseTerm); end; return l
::method parseTerm private
  l = self~parseFactor
  do while self~sign == "*" | self~sign == "/"; s = self~next; l = .SQLGeneralArithmetic~new(s, l, self~parseFactor); end; return l
::method parseFactor private
  if self~takeSign("-") then do
    v = self~parseFactor; if v~isA(.SQLGeneralLiteral) then if v~isNumber then return .SQLGeneralLiteral~new(word("-"v~value 0 - v~value, 1 + (v~value~left(1) == "-")), .true); return .SQLGeneralArithmetic~new("-", .SQLGeneralLiteral~new(0, .true), v)
  end
  if self~takeSign("+") then return self~parseFactor; return self~parseAtom

::method parseAtom private
  expose at
  select case self~kind
    when "N" then return .SQLGeneralLiteral~new(self~next, .true)
    when "S" then return .SQLGeneralLiteral~new(self~next, .false)
    when "O" then do
      if \self~takeSign("(") then self~unexpected
      if self~word == "SELECT" | (self~sign == "(" & self~queryAhead) then do
        q = self~queryHere; if q \== .nil then return q
      end
      v = self~parseOr; if self~sign == "," then self~unsupported("A list of values in parentheses is not read here"); self~needSign(")"); return v
    end
    when "W" then nop
    otherwise self~unexpected
  end
  w = self~word; if self~sign(1) \== "(" then do
    select case w
      when "NULL" then do; at += 1; return .SQLGeneralLiteral~new(.nil, .false); end
      when "TRUE", "FALSE" then do; at += 1; return .SQLGeneralLiteral~new(w, .false); end
      when "CASE" then return self~parseCase
      when "CURRENT" then self~unsupported("CURRENT" self~word(1) "is not read here")
      otherwise do; if wordPos(w, self~RESERVED) > 0 then self~unexpected; return .SQLGeneralColumn~new(self~next); end
    end
  end
  if w == "CASE" then return self~parseCase
  written = self~next; at += 1
  select case w
    when "CAST" then do; v = self~parseValue; self~needWord("AS"); t = self~word; if t \== "VARCHAR" then self~unsupported("Unsupported CAST target:" self~here); at += 1; if self~takeSign("(") then self~unsupported("CAST to VARCHAR with a length"); self~needSign(")"); return .SQLGeneralFunction~new("CAST", .array~of(v)); end
    when "COUNT", "SUM", "AVG", "MIN", "MAX" then do
      distinct = .false; arg = .nil; if w == "COUNT" & self~takeSign("*") then nop; else do; distinct = self~takeWord("DISTINCT"); if \distinct then ignore = self~takeWord("ALL"); arg = self~parseValue; end
      if self~sign == "," then self~unsupported(w "with two arguments"); self~needSign(")"); filter = .nil
      if self~word == "FILTER" then do; at += 1; self~needSign("("); self~needWord("WHERE"); filter = self~parseCondition; self~needSign(")"); end
      if self~word == "OVER" then do; if filter \== .nil then self~unsupported("FILTER in a window"); l = .array~new; if arg \== .nil then l~append(arg); return self~parseWindow(w, l, distinct); end; return .SQLGeneralAggregate~new(w, arg, distinct, filter)
    end
    otherwise nop
  end
  args = .array~new; if self~sign \== ")" then do until \self~takeSign(","); args~append(self~parseValue); end; self~needSign(")"); if self~word == "OVER" then do; if wordPos(w, .SQLGeneralWindow~KNOWN) = 0 then self~unsupported("Unknown in a window:" written); return self~parseWindow(w, args, .false); end
  if wordPos(w, "COALESCE NULLIF UPPER LOWER SUBSTR CHAR_LENGTH CHARACTER_LENGTH OCTET_LENGTH LENGTH TRIM LTRIM RTRIM CONCAT LEFT RIGHT ST_SRID ST_GEOMETRYTYPE ST_X ST_Y ST_WITHIN ST_INTERSECTS") = 0 then ,
    if \.SQLFunctionRegistry~has(w) then self~unsupported("Unsupported SQL function:" written)
  return .SQLGeneralFunction~new(w, args)
::method queryHere private                   /* SELECT ...): the query, or .nil when it is the beginning of a calculation, ((SELECT ...) + 1) */
  expose at
  mark = at; signal on syntax
  q = self~parseQuery; self~needSign(")"); return .SQLGeneralValueQuery~new(q)
syntax:
  c = condition("O"); at = mark; if self~word \== "SELECT" then return .nil
  signal off syntax; raise syntax 93.900 array(c~additional[1], "UNSUPPORTED")

::method parseWindow private                 /* OVER (PARTITION BY ... ORDER BY ... ROWS ...) */
  use strict arg name, args, distinct
  self~needWord("OVER"); if \self~takeSign("(") then self~unsupported("A window with a name is not read here"); parted = .array~new; order = .array~new; frame = .nil
  if self~takeWord("PARTITION") then do; self~needWord("BY"); do until \self~takeSign(","); parted~append(self~parseValue); end; end
  if self~word == "ORDER" then order = self~parseOrder
  if self~word == "ROWS" | self~word == "RANGE" then do
    frame = .array~of(self~next~upper); if self~takeWord("BETWEEN") then do; self~edge(frame); self~needWord("AND"); self~edge(frame); end; else do; self~edge(frame); frame~append("CURRENT"); frame~append(0); end
    if frame[1] == "RANGE" & (pos("ING", frame[2]) > 0 | pos("ING", frame[4]) > 0) then self~unsupported("RANGE with a number"); if order~items = 0 then self~unsupported("A frame without ORDER BY")
  end
  self~needSign(")"); return .SQLGeneralWindow~new(name, args, distinct, parted, order, frame)
::method edge private
  use strict arg frame
  if self~takeWord("UNBOUNDED") then do; if self~takeWord("PRECEDING") then frame~append("FIRST"); else do; self~needWord("FOLLOWING"); frame~append("LAST"); end; frame~append(0); return; end
  if self~takeWord("CURRENT") then do; self~needWord("ROW"); frame~append("CURRENT"); frame~append(0); return; end
  n = self~wholeNumber; if self~takeWord("PRECEDING") then frame~append("PRECEDING"); else do; self~needWord("FOLLOWING"); frame~append("FOLLOWING"); end; frame~append(n)
::method parseOrder private                  /* ORDER BY a DESC NULLS LAST, b -> .Array of .Array(value, descending, nulls) */
  self~needWord("ORDER"); self~needWord("BY"); order = .array~new
  do until \self~takeSign(",")
    v = self~parseValue; desc = .false; nulls = ""; if self~takeWord("DESC") then desc = .true; else ignore = self~takeWord("ASC")
    if self~takeWord("NULLS") then do; nulls = self~word; if nulls \== "FIRST" & nulls \== "LAST" then self~unexpected; ignore = self~next; end
    order~append(.array~of(v, desc, nulls))
  end
  return order

::method parseCase private
  self~needWord("CASE"); operand = .nil; if self~word \== "WHEN" then operand = self~parseValue; whens = .array~new
  do while self~takeWord("WHEN")
    if operand == .nil then c = self~parseCondition; else c = .SQLGeneralCompare~new(operand, "=", self~parseValue)
    self~needWord("THEN"); whens~append(.array~of(c, self~parseValue))
  end
  if whens~items = 0 then self~unexpected; other = .SQLGeneralLiteral~new(.nil, .false); if self~takeWord("ELSE") then other = self~parseValue; self~needWord("END")
  return .SQLGeneralCase~new(whens, other)

/* ---- what both kinds of query have ---- */
::class SQLGeneralQueryNode public
::attribute order
::attribute limit
::attribute offset
::attribute ties
::attribute ctes
::attribute parent
::attribute free                             /* columns of the queries around it, each an .Array(levels above this query, source, key) */
::attribute reader
::method init
  expose kept
  self~order = .nil; self~limit = .nil; self~offset = 0; self~ties = .false; self~ctes = .nil; self~parent = .nil; self~free = .array~new; kept = .directory~new
::method cteNamed                            /* name -> .Array(name, query, names) of this query or one around it */
  use strict arg name
  q = self
  do while q \== .nil
    if q~ctes \== .nil then do i = q~ctes~items to 1 by -1; if q~ctes[i][1]~caselessEquals(name) then if q~ctes[i][2] \== self then return q~ctes[i]; end
    q = q~parent
  end
  return .nil
::method path
  return "GENERAL_QUERY"
::method textOrder
  return .false
::method looseKeys                           /* are there tables joined by values that are equal and written in two ways? */
  return .false
::method linked
  return .true
::method rowsFor                             /* its rows for a row around it; the same values from outside give the same rows */
  expose kept
  use strict arg scope
  key = ""; do f over self~free
    s = scope; do f[1] - 1; s = s~parent; end
    v = .nil; r = s~rows[f[2]]; if r \== .nil then v = r[f[3]]; if v == .nil then key ||= "N;"; else do; v = v~string; key ||= v~length":"v; end
  end
  a = kept["K"key]; if a \== .nil then return a
  a = self~run(scope); kept["K"key] = a; return a
::method noteFree                            /* a name in this query belongs to a query around it */
  use strict arg depth, source, key
  self~reader~related = .true; do f over self~free; if f[1] = depth & f[2] = source & f[3] == key then return; end; self~free~append(.array~of(depth, source, key))
::method cut                                 /* OFFSET and the limit, over rows that are .Array(values, keys) */
  use strict arg rows, sorter
  if self~offset = 0 & self~limit == .nil then return rows
  first = self~offset + 1; last = rows~items; if self~limit \== .nil then last = min(last, self~offset + self~limit)
  if self~ties & sorter \== .nil & last >= first then do while last < rows~items; if sorter~compare(rows[last], rows[last + 1]) \= 0 then leave; last += 1; end
  if last < first then return .array~new; return rows~section(first, last - first + 1)
::method values private
  use strict arg rows
  out = .array~new(max(1, rows~items)); do r over rows; out~append(r[1]); end; return out

/* ---- UNION, EXCEPT, INTERSECT ---- */
::class SQLGeneralSet subclass SQLGeneralQueryNode public
::method init
  expose op all left right
  use strict arg op, all, left, right
  self~init:super
::method bind
  expose op all left right sorts
  use strict arg parent, reader
  self~parent = parent; self~reader = reader; holder = .SQLGeneralPassage~new(self, parent); left~bind(holder, reader); right~bind(holder, reader)
  n = left~outputNames~items; if n \= right~outputNames~items then reader~wrong(op "branches must project the same number of columns")
  do f over left~free; self~noteFree(f[1] - 1, f[2], f[3]); end; do f over right~free; self~noteFree(f[1] - 1, f[2], f[3]); end
  if self~order \== .nil then do
    sorts = .array~new
    do o over self~order
      v = o[1]; k = 0
      if v~isA(.SQLGeneralLiteral) then if v~isNumber then k = v~value
      if v~isA(.SQLGeneralColumn) then do i = 1 to n; if left~outputNames[i]~caselessEquals(v~reference) then do; k = i; leave; end; end
      if v~isA(.SQLGeneralColumn) & k = 0 then do i = 1 to n; x = left~outputNames[i]; if x~substr(x~lastPos(".") + 1)~caselessEquals(v~reference) then do; k = i; leave; end; end
      if \datatype(k, "W") then k = 0; if k < 1 | k > n then reader~wrong("ORDER BY currently requires a projected column:" v~name); sorts~append(k + 0); o[4] = left~outputColumns[k + 0]
    end
  end
::method outputNames
  expose left
  return left~outputNames
::method path
  expose op all
  if op == "UNION" then return word("UNION_DISTINCT UNION_ALL", 1 + all); return "SET_"op
::method outputColumns
  expose left right
  a = left~outputColumns; b = right~outputColumns; out = .array~new; do i = 1 to a~items; if a[i]~isText | b[i]~isText then out~append(a[i]~asText(b[i])); else out~append(a[i]); end; return out
::method run
  expose op all left right sorts
  use strict arg scope
  holder = .SQLGeneralScope~new(.array~new, scope); l = left~run(holder); r = right~run(holder); kinds = self~outputColumns
  select
    when op == "UNION" & all then do; out = l~copy; out~appendAll(r); end
    when op == "UNION" then do; out = .array~new; seen = .directory~new; do part over .array~of(l, r); do x over part; k = sqlGeneralRowKey(x, kinds); if seen~hasIndex(k) then iterate; seen[k] = 1; out~append(x); end; end; end
    otherwise do
      there = .directory~new; do x over r; k = sqlGeneralRowKey(x, kinds); if there~hasIndex(k) then there[k] += 1; else there[k] = 1; end; out = .array~new; seen = .directory~new
      do x over l
        k = sqlGeneralRowKey(x, kinds)
        if all then do; n = there[k]; if n == .nil then n = 0; if n > 0 then there[k] = n - 1; if (op == "INTERSECT") = (n > 0) then out~append(x); iterate; end
        if seen~hasIndex(k) then iterate; if (op == "INTERSECT") = there~hasIndex(k) then do; seen[k] = 1; out~append(x); end
      end
    end
  end
  sorter = .nil; rows = .array~new(max(1, out~items)); do x over out; keys = .array~new; if self~order \== .nil then do k over sorts; keys~append(x[k]); end; rows~append(.array~of(x, keys)); end
  if self~order \== .nil then do; sorter = .SQLGeneralSorter~new(self~order); rows~stableSortWith(sorter); end
  return self~values(self~cut(rows, sorter))
/* A level of names without tables, between a UNION and its parts */
::class SQLGeneralPassage
::attribute parent get
::attribute ctes get
::method init
  expose parent ctes owner
  use strict arg owner, parent
  ctes = owner~ctes
::method find
  return .nil
::method noteFree
  expose owner
  use strict arg depth, source, key
::attribute clause get
  return ""

/* ---- a table, a query in parentheses or a name of WITH, behind FROM ---- */
::class SQLGeneralSource public
::attribute join
::attribute table
::attribute alias
::attribute query
::attribute names
::attribute on
::attribute shared                           /* the names of USING */
::attribute columns                          /* name in capitals -> .Array(key, DatabaseColumn or SQLGeneralType, name) */
::attribute list                             /* the same, in order */
::attribute pushed                           /* a predicate that the table is asked with */
::method init
  expose indexes rows
  use strict arg join
  self~join = join; self~table = ""; self~alias = ""; self~query = .nil; self~names = .nil; self~on = .nil; self~shared = .nil; self~pushed = .nil; indexes = .directory~new; rows = .nil
::method bind
  expose object reader
  use strict arg owner, reader
  self~columns = .directory~new; self~list = .array~new; names = self~names
  if self~query == .nil then do
    c = owner~cteNamed(self~table)
    if c \== .nil then do; self~query = c[2]; names = c[3]; if self~alias == "" then self~alias = self~table; if c~items < 4 then do; c[2]~bind(.nil, reader); c[4] = 1; end; end
  end
  else self~query~bind(owner~parent, reader)
  if self~query \== .nil then do
    given = self~query~outputNames; kinds = self~query~outputColumns; if names \== .nil then do; if names~items \= given~items then reader~wrong("The list of names of" self~alias "has" names~items "names, and its query" given~items "columns"); given = names; end
    do i = 1 to given~items; n = given[i]; if n~pos("(") = 0 & n~pos("'") = 0 then n = n~substr(n~lastPos(".") + 1); self~addColumn(n, i, kinds[i]); end; return
  end
  object = reader~table(self~table); reader~reading(self); do c over object~definition~columns; self~addColumn(c~name, c~name, c); end
::method addColumn private
  use strict arg name, key, column
  x = .array~of(key, column, name); self~list~append(x); u = name~upper; if self~columns~hasIndex(u) then self~columns[u] = .array~of("", .nil, name); else self~columns[u] = x
::method answersTo                           /* is this its name?  A table with an alias has no other name */
  use strict arg qualifier
  if self~alias \== "" then return self~alias~caselessEquals(qualifier); if self~table~caselessEquals(qualifier) then return .true
  return self~table~substr(self~table~lastPos(".") + 1)~caselessEquals(qualifier) & qualifier~pos(".") = 0
::method displayName
  if self~alias \== "" then return self~alias; return self~table
::method free
  if self~query == .nil then return .array~new; return self~query~free
::method rowsNow                             /* scope: that of the query around the one whose FROM this is */
  expose rows reader
  use strict arg scope
  if rows \== .nil then return rows
  if self~query \== .nil then do
    if self~query~free~items > 0 then return self~query~rowsFor(scope); rows = self~query~rowsFor(scope); return rows
  end
  if self~pushed == .nil then rs = reader~engine~selectAll(self~table); else rs = reader~engine~selectWhere(self~table, self~pushed)
  if rs~status \= .Error~SUCCESS then raise syntax 93.900 array(rs~message~string, "ENGINE", "")
  reader~scanned += rs~rowsScanned; rows = rs~rows; return rows
::method indexOn                             /* what is worked out from a row -> the rows with it; kept when the rows are */
  expose indexes rows
  use strict arg expression, place, width, scope, now
  id = expression~signature; if now == rows then if indexes~hasIndex(id) then return indexes[id]
  x = .directory~new; s = .SQLGeneralScope~new(.array~new(width), scope)
  do r over now
    s~rows[place] = r; v = expression~evaluate(s); if v == .nil then iterate; k = sqlGeneralLooseKey(v); l = x[k]; if l == .nil then do; l = .array~new; x[k] = l; end; l~append(r)
  end
  if now == rows then indexes[id] = x; return x

/* ---- SELECT ---- */
::class SQLGeneralSelect subclass SQLGeneralQueryNode public
::attribute distinct
::attribute items
::attribute sources
::attribute where
::attribute groups
::attribute having
::attribute aggregates
::attribute windows                          /* the windows of its list and of ORDER BY */
::attribute clause
::attribute outputNames
::attribute outputColumns
::method init
  self~init:super; self~distinct = .false; self~items = .array~new; self~sources = .array~new; self~where = .nil; self~groups = .array~new; self~having = .nil; self~aggregates = .false; self~windows = .array~new; self~clause = ""; self~outputNames = .array~new; self~outputColumns = .array~new

/* A name -> .Array(number of the source, key, column, name), or .nil when it is not here */
::method find
  use strict arg reference
  p = reference~lastPos("."); hits = .array~new
  if p > 0 then do
    qualifier = reference~left(p - 1); n = reference~substr(p + 1)~upper
    do i = 1 to self~sources~items; s = self~sources[i]; if s~columns == .nil then iterate; if \s~answersTo(qualifier) then iterate; c = s~columns[n]; if c == .nil then iterate; hits~append(.array~of(i, c[1], c[2], c[3])); end
  end
  else do
    n = reference~upper
    do i = 1 to self~sources~items; s = self~sources[i]; if s~columns == .nil then iterate; c = s~columns[n]; if c == .nil then iterate; if hits~items > 0 & s~shared \== .nil then do; known = .false; do x over s~shared; if x~caselessEquals(n) then known = .true; end; if known then iterate; end; hits~append(.array~of(i, c[1], c[2], c[3])); end
  end
  if hits~items = 0 then return .nil; if hits~items > 1 then self~noName(reference, "AMBIGUOUS"); if hits[1][2] == "" then self~noName(reference, "AMBIGUOUS"); return hits[1]
::method noName
  use strict arg reference, why = ""
  word = "projection column"; if self~clause == "WHERE" then word = "WHERE column"
  kind = "NAME"; n = reference~substr(reference~lastPos(".") + 1)~upper; do s over self~sources; if s~columns \== .nil then if s~columns~hasIndex(n) then kind = "QUALIFIER"; end
  self~reader~wrong("Unknown or ambiguous" word":" reference, kind)

::method bind
  expose outputs orders groupSigns filters steps
  use strict arg parent, reader
  self~parent = parent; self~reader = reader
  if self~sources~items = 0 then reader~unsupported("SELECT requires FROM")
  do s over self~sources
    s~bind(self, reader)
    if s~shared \== .nil then do
      if wordPos(s~join, "INNER LEFT") = 0 then reader~unsupported("USING with" s~join "JOIN"); place = self~sources~index(s); on = .nil
      do n over s~shared
        b = s~columns[n~upper]; a = .nil; k = 0; do i = 1 to place - 1; c = self~sources[i]~columns[n~upper]; if c \== .nil then if a == .nil then do; a = c; k = i; end; end; if a == .nil | b == .nil then self~noName(n)
        c = .SQLGeneralCompare~new(.SQLGeneralColumn~new(n, .array~of(k, a[1], a[2], a[3])), "=", .SQLGeneralColumn~new(n, .array~of(place, b[1], b[2], b[3]))); if on == .nil then on = c; else on = .SQLGeneralLogic~new("AND", on, c)
      end
      s~on = on
    end
  end
  do i = 2 to self~sources~items; if wordPos(self~sources[i]~join, "RIGHT FULL") > 0 then do j = 2 to i - 1; if self~sources[j]~join == "COMMA" then reader~unsupported("A comma before" self~sources[i]~join "JOIN"); end; end
  do s over self~sources; if s~query \== .nil then do f over s~free; self~noteFree(f[1], f[2], f[3]); end; end
  self~clause = "WHERE"; do s over self~sources; if s~on \== .nil then do; s~on~bind(self, .false); end; end; if self~where \== .nil then self~where~bind(self, .false)
  self~clause = "GROUP"; aliases = .directory~new; do i over self~items; if i[2] \== "" then aliases[i[2]~upper] = i[1]; end
  do i = 1 to self~groups~items
    g = self~groups[i]; if g~isA(.SQLGeneralLiteral) then reader~unsupported("GROUP BY with a constant")
    if g~isA(.SQLGeneralColumn) then if g~reference~pos(".") = 0 then if self~find(g~reference) == .nil & aliases~hasIndex(g~reference~upper) then do; g = aliases[g~reference~upper]; self~groups[i] = g; end
    g~bind(self, .false)
  end
  self~clause = "SELECT"; outputs = .array~new
  do i over self~items
    if i[1] == "*" then do
      hit = .false
      do k = 1 to self~sources~items
        s = self~sources[k]; if i[2] \== "" then if \s~answersTo(i[2]) then iterate; hit = .true; if s~shared \== .nil then reader~unsupported("* with USING")
        do c over s~list; if c[1] == "" then iterate; x = .SQLGeneralColumn~new(c[3], .array~of(k, c[1], c[2], c[3])); x~bind(self, .false); outputs~append(x); if self~sources~items > 1 then self~outputNames~append(s~displayName"."c[3]); else self~outputNames~append(c[3]); end
      end
      if \hit then self~noName(i[3]); iterate
    end
    i[1]~bind(self, .true); outputs~append(i[1]); name = i[2]
    if name == "" then do; name = i[3]; if i[1]~isA(.SQLGeneralColumn) then if i[1]~depth = 0 & name~pos(".") = 0 then name = i[1]~name; end
    self~outputNames~append(name)
  end
  do o over outputs; self~outputColumns~append(o~type); end
  if self~having \== .nil then do; self~clause = "HAVING"; k = self~windows~items; self~having~bind(self, .true); if self~windows~items > k then reader~wrong("A window cannot stand in HAVING"); end
  orders = .array~new
  if self~order \== .nil then do
    self~clause = "ORDER"
    do o over self~order
      v = o[1]; k = 0; n = outputs~items
      if v~isA(.SQLGeneralLiteral) then if v~isNumber then do; k = v~value; if \datatype(k, "W") then k = 0; if k < 1 | k > n then reader~wrong("ORDER BY" v~value "is not in the list of SELECT"); end
      if k = 0 & v~isA(.SQLGeneralColumn) then if v~reference~pos(".") = 0 then do i = 1 to self~items~items; if self~items[i][2]~caselessEquals(v~reference) & self~items[i][2] \== "" then do; k = outputs~index(self~items[i][1]); leave; end; end
      if k > 0 then do; orders~append(k + 0); o[4] = outputs[k + 0]~type; iterate; end
      v~bind(self, .true); o[4] = v~type; do i = 1 to n; if outputs[i]~signature == v~signature then do; k = i; leave; end; end
      if k > 0 then do; orders~append(k); iterate; end; if self~distinct then reader~wrong("ORDER BY with DISTINCT needs a column of the list:" v~name); orders~append(v)
    end
  end
  if self~aggregates | self~groups~items > 0 | self~having \== .nil then do
    self~aggregates = .true; groupSigns = .set~new; do g over self~groups; groupSigns~put(g~signature); end
    do o over outputs; o~onlyGrouped(groupSigns, reader); end; if self~having \== .nil then self~having~onlyGrouped(groupSigns, reader); do o over orders; if \o~isA(.String) then o~onlyGrouped(groupSigns, reader); end
  end
  self~plan

/* Which part of WHERE is asked when, and by what the rows of a table are found */
::method plan private
  expose filters steps
  n = self~sources~items; filters = .array~new; do i = 1 to n; filters~append(.array~new); end; conjuncts = .array~new; if self~where \== .nil then self~where~conjuncts(conjuncts)
  outer = 0; do i = 2 to n; if wordPos(self~sources[i]~join, "RIGHT FULL") > 0 then outer = i; end
  steps = .array~new; do i = 1 to n; steps~append(.array~new); end
  do c over conjuncts
    p = max(1, c~lastSource); if p < outer then p = outer; l = filters[p]
    if c~hasQuery then l~append(c); else l~insert(c, .nil)
    if c~hasQuery | p \= c~lastSource then nop; else if wordPos(self~sources[p]~join, "FIRST COMMA CROSS INNER") > 0 then self~equality(c, p, steps[p])
    /* a condition on one table alone goes to the table, which may have an index */
    one = c~onlySource; if one > 0 & outer = 0 then if wordPos(self~sources[one]~join, "FIRST COMMA CROSS INNER") > 0 then if self~sources[one]~query == .nil then do; x = c~plainPredicate; if x \== .nil then if self~sources[one]~pushed == .nil then self~sources[one]~pushed = x; else self~sources[one]~pushed = .SQLLogicalPredicate~new("AND", self~sources[one]~pushed, x); end
  end
  do i = 2 to n; if self~sources[i]~on == .nil then iterate; l = .array~new; self~sources[i]~on~conjuncts(l); do c over l; if \c~hasQuery then self~equality(c, i, steps[i]); end; end
::method looseKeys
  expose steps
  do l over steps; do p over l
    a = p[1]~type; b = p[2]~type; if a~column == .nil | b~column == .nil then iterate
    if wordPos(a~type, "INTEGER DECIMAL") > 0 & wordPos(b~type, "INTEGER DECIMAL") > 0 then if a~type == "DECIMAL" | b~type == "DECIMAL" then return .true
    if a~fixed | a~padded | a~caseless | b~fixed | b~padded | b~caseless then return .true
  end; end
  return .false
::method textOrder                           /* dev23: does ORDER BY go by a column of texts?  '10' is before '9' there, and only the reader of trees knows the column */
  if self~order \== .nil then do o over self~order; if o[4] \== .nil then if o[4]~column \== .nil then if wordPos(o[4]~column~type, "VARCHAR TEXT") > 0 then return .true; end; return .false
::method linked
  expose steps
  do i = 2 to steps~items; if steps[i]~items = 0 then return .false; end; return .true
::method equality private                    /* a = b, one side of source p alone and the other of those before it: .Array(the side of p, the other) */
  use strict arg c, p, found
  if \c~isA(.SQLGeneralCompare) then return; if c~operator \== "=" then return
  a = c~left; b = c~right; do 2; if a~onlySource = p & b~lastSource < p then do; found~append(.array~of(a, b)); return; end; x = a; a = b; b = x; end

::method joined private                      /* -> the rows of FROM and WHERE, each an .Array with a row of each source */
  expose filters steps
  use strict arg scope
  n = self~sources~items; now = .array~of(.array~new(n)); s = .SQLGeneralScope~new(.nil, scope)
  do p = 1 to n
    src = self~sources[p]; right = src~rowsNow(scope); join = src~join; on = src~on; next = .array~new; index = .nil; probe = .nil
    if steps[p]~items > 0 & right~items > 1 then if (now~items > 1 | n = 1 | src~query == .nil) then do; probe = steps[p][1][2]; index = src~indexOn(steps[p][1][1], p, n, scope, right); end
    used = .nil; if join == "RIGHT" | join == "FULL" then used = .set~new
    do l over now
      s~rows = l; if index == .nil then those = right; else do; v = probe~evaluate(s); those = .nil; if v \== .nil then those = index[sqlGeneralLooseKey(v)]; if those == .nil then those = .array~new; end; hit = .false
      do r over those
        x = l~copy; x[p] = r; if on \== .nil then do; s~rows = x; if on~evaluate(s) \== .true then iterate; end; hit = .true; if used \== .nil then used~put(r); next~append(x)
      end
      if \hit & (join == "LEFT" | join == "FULL") then next~append(l~copy)
    end
    if used \== .nil then do r over right; if used~hasIndex(r) then iterate; x = .array~new(n); x[p] = r; next~append(x); end
    do f over filters[p]
      if next~items = 0 then leave; kept = .array~new; do x over next; s~rows = x; if f~evaluate(s) == .true then kept~append(x); end; next = kept
    end
    now = next; if now~items = 0 then if outerBehind(self, p) = 0 then return now
  end
  return now

::method run
  expose outputs orders
  use strict arg scope
  rows = self~joined(scope); scopes = .array~new(max(1, rows~items))
  if \self~aggregates then do r over rows; scopes~append(.SQLGeneralScope~new(r, scope)); end
  else do
    groups = .directory~new; n = self~sources~items
    if self~groups~items = 0 then do; x = .array~new(n); if rows~items > 0 then x = rows[1]; s = .SQLGeneralScope~new(x, scope); s~group = rows; scopes~append(s); end
    else do r over rows
      s = .SQLGeneralScope~new(r, scope); k = ""; do g over self~groups; k ||= sqlGeneralKey(g~evaluate(s), g~type); end
      h = groups["K"k]; if h == .nil then do; s~group = .array~of(r); groups["K"k] = s; scopes~append(s); end; else h~group~append(r)
    end
  end
  out = .array~new(max(1, scopes~items)); seen = .directory~new
  if self~windows~items > 0 then do
    if self~having \== .nil then do; kept = .array~new; do s over scopes; if self~having~evaluate(s) == .true then kept~append(s); end; scopes = kept; end; do w over self~windows; w~work(scopes); end
  end
  do s over scopes
    if self~having \== .nil & self~windows~items = 0 then if self~having~evaluate(s) \== .true then iterate
    values = .array~new(outputs~items); do i = 1 to outputs~items; values[i] = outputs[i]~evaluate(s); end
    if self~distinct then do; k = sqlGeneralRowKey(values, self~outputColumns); if seen~hasIndex(k) then iterate; seen[k] = 1; end
    keys = .array~new; do o over orders; if o~isA(.String) then keys[keys~size + 1] = values[o]; else keys[keys~size + 1] = o~evaluate(s); end
    out~append(.array~of(values, keys))
  end
  sorter = .nil; if orders~items > 0 then do; sorter = .SQLGeneralSorter~new(self~order); out~stableSortWith(sorter); end
  return self~values(self~cut(out, sorter))
::routine outerBehind
  use strict arg q, p
  do i = p + 1 to q~sources~items; if wordPos(q~sources[i]~join, "RIGHT FULL") > 0 then return i; end; return 0

/* The rows that the names of one query stand for, and those of the query around it */
::class SQLGeneralScope public
::attribute rows
::attribute parent
::attribute group                            /* the rows of a group, or .nil */
::attribute sums
::method init
  use strict arg rows, parent
  self~rows = rows; self~parent = parent; self~group = .nil; self~sums = .nil

/* NULL is the lowest value, as in the methods above */
::class SQLGeneralSorter public
::method init
  expose order n
  use strict arg order
  n = order~items
::method compare
  expose order n
  use strict arg a, b
  do i = 1 to n
    l = a[2][i]; r = b[2][i]; o = order[i]; if l == .nil & r == .nil then iterate
    if l == .nil | r == .nil then do; c = -1; if r == .nil then c = 1; if o[3] \== "" then do; if o[3] == "LAST" then return 0 - c; return c; end; end
    else c = sqlGeneralOrder(l, r, o[4])
    if c \= 0 then if o[2] then return 0 - c; else return c
  end
  return 0

/* What kind of values a column of a query has */
::class SQLGeneralType public
::attribute type
::attribute fixed
::attribute padded
::attribute caseless
::attribute column
::attribute isText
::method init
  use strict arg column = .nil, text = .false, caseless = .false
  self~column = column; self~type = "UNKNOWN"; self~fixed = .false; self~padded = .false; self~caseless = caseless; self~isText = text
  if column \== .nil then do; self~type = column~type; self~fixed = column~fixed == .true; self~padded = column~padded == .true; self~caseless = column~caseless == .true; self~isText = wordPos(column~type, "INTEGER DECIMAL UNKNOWN") = 0; end
::method asText
  use strict arg other
  x = .SQLGeneralType~new(.nil, .true, self~caseless | other~caseless); x~padded = self~padded | other~padded | self~fixed | other~fixed; return x
::method unicode
  return .false

/* ---- what a condition and a value are made of ---- */
::class SQLGeneralNode public
::attribute isCondition
::attribute type
::attribute lastSource                       /* the highest number of a source of this query that is read, or 0 */
::attribute firstSource
::attribute hasQuery
::attribute hasSum
::method init
  self~isCondition = .false; self~type = .SQLGeneralType~new; self~lastSource = 0; self~firstSource = 0; self~hasQuery = .false; self~hasSum = .false
::method textType                            /* the kind of a text that is no column */
  use strict arg q, text, caseless
  t = .SQLGeneralType~new(.nil, text, caseless); if text then do; t~caseless = caseless | q~reader~caseless; t~padded = q~reader~padded; end; return t
::method parts                               /* the nodes within */
  return .array~new
::method bind
  use strict arg q, sums
  do x over self~parts; x~bind(q, sums); self~reads(x); end
::method reads
  use strict arg x
  self~lastSource = max(self~lastSource, x~lastSource); if x~firstSource > 0 then if self~firstSource = 0 | x~firstSource < self~firstSource then self~firstSource = x~firstSource
  if x~hasQuery then self~hasQuery = .true; if x~hasSum then self~hasSum = .true
::method onlySource                          /* the one source that is read, or 0 */
  if self~hasQuery | self~hasSum then return 0; if self~firstSource = self~lastSource then return self~lastSource; return 0
::method conjuncts
  use strict arg list
  list~append(self)
::method plainPredicate
  return .nil
::method signature
  s = self~class~id"/"self~label"("; do x over self~parts; s ||= x~signature","; end; return s")"
::method label
  return ""
::method name
  return self~label
::method onlyGrouped
  use strict arg signs, reader
  if signs~hasIndex(self~signature) then return; do x over self~parts; x~onlyGrouped(signs, reader); end

::class SQLGeneralLiteral subclass SQLGeneralNode public
::attribute value
::attribute isNumber
::method init
  use strict arg value, number
  self~init:super; self~value = value; self~isNumber = number; if \number & value \== .nil then self~type = .SQLGeneralType~new(.nil, .true)
::method bind
  use strict arg q, sums
  if \self~isNumber & self~value \== .nil then self~type = self~textType(q, .true, .false)
::method evaluate
  expose value
  return value
::method label
  if self~value == .nil then return "NULL"; return self~isNumber":"self~value

::class SQLGeneralColumn subclass SQLGeneralNode public
::attribute reference
::attribute name
::attribute depth
::attribute source
::attribute key
::attribute column
::method init
  expose given
  use strict arg reference, given = .nil
  self~init:super; self~reference = reference; self~name = reference; self~depth = 0
::method bind
  expose given depth source key
  use strict arg q, sums
  hit = given; depth = 0; at = q
  if hit == .nil then do while at \== .nil
    hit = at~find(self~reference); if hit \== .nil then leave; at = at~parent; depth += 1
  end
  if hit == .nil then q~noName(self~reference)
  source = hit[1]; key = hit[2]; c = hit[3]; self~name = hit[4]; self~column = .nil
  if c~isA(.SQLGeneralType) then self~type = c; else do; self~type = .SQLGeneralType~new(c); end; self~column = self~type~column
  if depth = 0 then do; self~lastSource = source; self~firstSource = source; end
  else do; at = q; do d = depth to 1 by -1; at~noteFree(d, source, key); at = at~parent; end; end
::method evaluate
  expose depth source key
  use strict arg scope
  do depth; scope = scope~parent; end; r = scope~rows[source]; if r == .nil then return .nil; return r[key]
::method signature
  expose depth source key
  return "C"depth"."source"."key
::method onlyGrouped
  expose depth
  use strict arg signs, reader
  if depth > 0 then return; if signs~hasIndex(self~signature) then return; reader~wrong("Projected expression is not in GROUP BY:" self~reference)

::class SQLGeneralArithmetic subclass SQLGeneralNode public
::method init
  expose op left right
  use strict arg op, left, right
  self~init:super
::method parts
  expose left right
  return .array~of(left, right)
::method label
  expose op
  return op
::method bind
  expose op left right
  use strict arg q, sums
  self~bind:super(q, sums); if op == "||" then self~type = self~textType(q, .true, left~type~caseless | right~type~caseless)
::method evaluate
  expose op left right
  use strict arg scope
  a = left~evaluate(scope); b = right~evaluate(scope); if a == .nil | b == .nil then return .nil
  if op == "||" then do
    if .NoSQLUnicodeSupport~isUnicodeValue(a) | .NoSQLUnicodeSupport~isUnicodeValue(b) then return .NoSQLUnicodeSupport~text(.NoSQLUnicodeSupport~raw(a) || .NoSQLUnicodeSupport~raw(b)); return a~string || b~string
  end
  a = a~string~strip; b = b~string~strip
  if \datatype(a, "N") then .SQLGeneralQuery~wrong("Arithmetic on a value that is no number:" a); if \datatype(b, "N") then .SQLGeneralQuery~wrong("Arithmetic on a value that is no number:" b)
  select case op
    when "+" then return a + b
    when "-" then return a - b
    when "*" then return a * b
    otherwise if b = 0 then .SQLGeneralQuery~wrong("Division by zero"); return sqlQuotient(a, b)
  end

::class SQLGeneralCompare subclass SQLGeneralNode public
::attribute left get
::attribute right get
::attribute operator get
::method init
  expose left operator right
  use strict arg left, operator, right
  self~init:super; self~isCondition = .true
::method parts
  expose left right
  return .array~of(left, right)
::method label
  expose operator
  return operator
::method evaluate
  expose left right operator
  use strict arg scope
  a = left~evaluate(scope); if a == .nil then return .nil; b = right~evaluate(scope); if b == .nil then return .nil
  return sqlGeneralCompare(a, operator, b, left, right)
::method plainPredicate                      /* N = 5, for the table itself */
  expose left right operator
  if left~isA(.SQLGeneralColumn) & right~isA(.SQLGeneralLiteral) then do; c = left; v = right; op = operator; end
  else if right~isA(.SQLGeneralColumn) & left~isA(.SQLGeneralLiteral) then do; c = right; v = left; op = operator~translate("><", "<>"); if op == "><" then op = "<>"; end; else return .nil
  if c~depth > 0 | v~value == .nil | c~column == .nil then return .nil
  if wordPos(c~column~type, "INTEGER DECIMAL") > 0 then do; if \v~isNumber then return .nil; if c~column~type == "INTEGER" & \datatype(v~value, "W") then return .nil; end; else if v~isNumber | c == right then return .nil
  x = v~value; if v~isNumber then if datatype(x, "W") then x = trunc(x); return .SQLComparisonPredicate~new(c~name, op, x)

::class SQLGeneralLogic subclass SQLGeneralNode public
::method init
  expose op left right
  use strict arg op, left, right
  self~init:super; if \left~isCondition | \right~isCondition then .SQLGeneralQuery~unsupported(op "needs conditions"); self~isCondition = .true
::method parts
  expose left right
  return .array~of(left, right)
::method label
  expose op
  return op
::method conjuncts
  expose op left right
  use strict arg list
  if op == "AND" then do; left~conjuncts(list); right~conjuncts(list); end; else list~append(self)
::method evaluate
  expose op left right
  use strict arg scope
  a = left~evaluate(scope); stop = op == "OR"; if a == stop & a \== .nil then return a; b = right~evaluate(scope); if b \== .nil then if b == stop then return b; if a == .nil | b == .nil then return .nil; return \stop

::class SQLGeneralNot subclass SQLGeneralNode public
::method init
  expose child
  use strict arg child
  self~init:super; if \child~isCondition then .SQLGeneralQuery~unsupported("NOT needs a condition"); self~isCondition = .true
::method parts
  expose child
  return .array~of(child)
::method evaluate
  expose child
  use strict arg scope
  a = child~evaluate(scope); if a == .nil then return .nil; return \a

::class SQLGeneralIsNull subclass SQLGeneralNode public
::method init
  expose child not
  use strict arg child, not
  self~init:super; self~isCondition = .true
::method parts
  expose child
  return .array~of(child)
::method label
  expose not
  return not
::method evaluate
  expose child not
  use strict arg scope
  return (child~evaluate(scope) == .nil) \= not
::method plainPredicate
  expose child not
  if \child~isA(.SQLGeneralColumn) then return .nil; if child~column == .nil | child~depth > 0 then return .nil; return .SQLNullPredicate~new(child~name, not)

::class SQLGeneralLike subclass SQLGeneralNode public
::method init
  expose value pattern escape
  use strict arg value, pattern, escape
  self~init:super; self~isCondition = .true
::method parts
  expose value pattern escape
  l = .array~of(value, pattern); if escape \== .nil then l~append(escape); return l
::method evaluate
  expose value pattern escape
  use strict arg scope
  v = value~evaluate(scope); p = pattern~evaluate(scope); if v == .nil | p == .nil then return .nil
  if escape == .nil then do; if value~type~caseless then do; v = sqlUpperText(v); p = sqlUpperText(p); end; return .SQLLikePredicate~new(.SQLLiteralValueExpression~new(v), .SQLLiteralValueExpression~new(p))~evaluate(.nil, .SQLNoColumns); end
  e = escape~evaluate(scope); if e == .nil then return .nil; e = e~string; if e~length \= 1 then .SQLGeneralQuery~wrong("ESCAPE takes one character"); v = v~string; p = p~string; if value~type~caseless then do; v = v~upper; p = p~upper; e = e~upper; end
  kinds = .array~new; i = 1; do while i <= p~length; c = p~subChar(i); if c == e then do; i += 1; if i > p~length then .SQLGeneralQuery~wrong("ESCAPE at the end of a pattern"); kinds~append("="p~subChar(i)); end; else if c == "%" | c == "_" then kinds~append(c); else kinds~append("="c); i += 1; end
  return matchesKinds(v, kinds, 1, 1)
::routine matchesKinds
  use strict arg v, kinds, i, k
  do while k <= kinds~items
    c = kinds[k]; if c == "%" then do; do j = i to v~length + 1; if matchesKinds(v, kinds, j, k + 1) then return .true; end; return .false; end
    if i > v~length then return .false; if c \== "_" then if c~substr(2) \== v~subChar(i) then return .false; i += 1; k += 1
  end
  return i > v~length

::class SQLGeneralIn subclass SQLGeneralNode public
::method init
  expose left items
  use strict arg left, items
  self~init:super; self~isCondition = .true
::method parts
  expose left items
  l = .array~of(left); l~appendAll(items); return l
::method evaluate
  expose left items
  use strict arg scope
  a = left~evaluate(scope); unknown = a == .nil; do x over items; b = x~evaluate(scope); if b == .nil then unknown = .true; else if a \== .nil then if sqlGeneralCompare(a, "=", b, left, x) then return .true; end; if unknown then return .nil; return .false
::method plainPredicate
  expose left items
  if \left~isA(.SQLGeneralColumn) then return .nil; if left~column == .nil | left~depth > 0 then return .nil; l = .array~new
  do x over items; if \x~isA(.SQLGeneralLiteral) then return .nil; if x~value == .nil then return .nil; if wordPos(left~column~type, "INTEGER DECIMAL") > 0 then do; if \x~isNumber then return .nil; if \datatype(x~value, "W") then return .nil; end; else if x~isNumber then return .nil; v = x~value; if x~isNumber then v = trunc(v); l~append(.SQLLiteralValueExpression~new(v)); end
  return .SQLInPredicate~new(.SQLColumnValueExpression~new(left~name), l, .false)

/* ---- queries within ---- */
::class SQLGeneralQueryHolder subclass SQLGeneralNode
::attribute query get
::method init
  expose query
  use strict arg query
  self~init:super
::method bind
  expose query
  use strict arg q, sums
  self~bind:super(q, sums); query~bind(q, q~reader); self~hasQuery = .true
  /* what it reads of this query: so its condition waits for that source */
  do f over query~free; if f[1] = 1 then do; self~lastSource = max(self~lastSource, f[2]); if self~firstSource = 0 | f[2] < self~firstSource then self~firstSource = f[2]; end; end
::method one
  expose query
  if query~outputNames~items \= 1 then query~reader~wrong("A subquery that stands for a value has one column, not" query~outputNames~items)
::method signature
  return "Q"self~identityHash
::method onlyGrouped
  expose query
  use strict arg signs, reader
  do x over self~parts; x~onlyGrouped(signs, reader); end
  do f over query~free; if f[1] = 1 then if \signs~hasIndex("C0."f[2]"."f[3]) then reader~wrong("Projected expression is not in GROUP BY:" f[3]); end

::class SQLGeneralValueQuery subclass SQLGeneralQueryHolder public
::method bind
  use strict arg q, sums
  self~bind:super(q, sums); self~one; self~type = self~query~outputColumns[1]
::method evaluate
  use strict arg scope
  r = self~query~rowsFor(scope); if r~items = 0 then return .nil; if r~items > 1 then self~query~reader~wrong("Scalar subquery returned more than one row"); return r[1][1]

::class SQLGeneralExists subclass SQLGeneralQueryHolder public
::method init
  use strict arg query
  self~init:super(query); self~isCondition = .true
::method evaluate
  use strict arg scope
  return self~query~rowsFor(scope)~items > 0

::class SQLGeneralInQuery subclass SQLGeneralQueryHolder public
::method init
  expose left made
  use strict arg left, query
  self~init:super(query); self~isCondition = .true; made = .identityTable~new
::method parts
  expose left
  return .array~of(left)
::method bind
  use strict arg q, sums
  self~bind:super(q, sums); self~one
::method evaluate
  expose left made
  use strict arg scope
  rows = self~query~rowsFor(scope); if rows~items = 0 then return .false; a = left~evaluate(scope); if a == .nil then return .nil
  m = made[rows]; if m == .nil then do; m = .directory~new; m["NULL"] = .false; do r over rows; v = r[1]; if v == .nil then do; m["NULL"] = .true; iterate; end; k = "V"sqlGeneralLooseKey(v); l = m[k]; if l == .nil then m[k] = .array~of(v); else if l~items < 9 | \l~hasItem(v) then l~append(v); end; made[rows] = m; end
  l = m["V"sqlGeneralLooseKey(a)]; if l \== .nil then do v over l; if sqlGeneralCompare(a, "=", v, left, self) then return .true; end; if m["NULL"] then return .nil; return .false

::class SQLGeneralQuantified subclass SQLGeneralQueryHolder public
::method init
  expose left op all
  use strict arg left, op, all, query
  self~init:super(query); self~isCondition = .true
::method parts
  expose left
  return .array~of(left)
::method bind
  use strict arg q, sums
  self~bind:super(q, sums); self~one
::method evaluate
  expose left op all
  use strict arg scope
  rows = self~query~rowsFor(scope); if rows~items = 0 then return all; a = left~evaluate(scope); if a == .nil then return .nil; unknown = .false
  do r over rows; v = r[1]; if v == .nil then do; unknown = .true; iterate; end; if sqlGeneralCompare(a, op, v, left, self) \= all then return \all; end; if unknown then return .nil; return all

/* ---- CASE, functions, sums ---- */
::class SQLGeneralCase subclass SQLGeneralNode public
::method init
  expose whens other
  use strict arg whens, other
  self~init:super
::method parts
  expose whens other
  l = .array~new; do w over whens; l~append(w[1]); l~append(w[2]); end; l~append(other); return l
::method bind
  expose whens other
  use strict arg q, sums
  self~bind:super(q, sums); text = other~type~isText; caseless = other~type~caseless; do w over whens; if w[2]~type~isText then text = .true; if w[2]~type~caseless then caseless = .true; end; self~type = self~textType(q, text, caseless)
::method evaluate
  expose whens other
  use strict arg scope
  do w over whens; if w[1]~evaluate(scope) == .true then return w[2]~evaluate(scope); end; return other~evaluate(scope)

::class SQLGeneralFunction subclass SQLGeneralNode public
::method init
  expose name arguments
  use strict arg name, arguments
  self~init:super; if name == "COALESCE" & arguments~items < 2 then .SQLGeneralQuery~unsupported("COALESCE requires two arguments"); if name == "NULLIF" & arguments~items \= 2 then .SQLGeneralQuery~unsupported("NULLIF requires two arguments")
::method parts
  expose arguments
  return arguments
::method label
  expose name
  return name
::method bind
  expose name arguments
  use strict arg q, sums
  self~bind:super(q, sums); text = .false; caseless = .false; do a over arguments; if a~type~caseless then caseless = .true; if a~type~isText then text = .true; end
  select
    when name == "COALESCE" then self~type = self~textType(q, text, caseless)
    when name == "NULLIF" then self~type = arguments[1]~type
    when wordPos(name, "CHAR_LENGTH CHARACTER_LENGTH OCTET_LENGTH LENGTH ST_X ST_Y ST_SRID") > 0 then nop
    when wordPos(name, "CAST UPPER LOWER SUBSTR TRIM LTRIM RTRIM CONCAT LEFT RIGHT") > 0 then self~type = self~textType(q, .true, caseless)
    otherwise self~type = .SQLGeneralType~new(.nil, .false, caseless)
  end
::method evaluate
  expose name arguments
  use strict arg scope
  if name == "COALESCE" then do; do a over arguments; v = a~evaluate(scope); if v \== .nil then return v; end; return .nil; end
  values = .array~new(arguments~items); do i = 1 to arguments~items; values[i] = arguments[i]~evaluate(scope); end
  select
    when name == "NULLIF" then do; if values[1] == .nil | values[2] == .nil then return values[1]; if sqlGeneralCompare(values[1], "=", values[2], arguments[1], arguments[2]) then return .nil; return values[1]; end
    when name == "CAST" then do; if values[1] == .nil then return .nil; if .NoSQLUnicodeSupport~isUnicodeValue(values[1]) then return values[1]; return values[1]~string; end
    when .SQLFunctionRegistry~has(name) then do; refs = .array~new(arguments~items); do i = 1 to arguments~items; refs[i] = .nil; if arguments[i]~isA(.SQLGeneralColumn) then refs[i] = arguments[i]~reference; end; return .SQLFunctionRegistry~call(name, values, refs); end
    when wordPos(name, "TRIM LTRIM RTRIM CONCAT LEFT RIGHT LENGTH") > 0 then return sqlTextFunctionValue(name, values)
    otherwise l = .array~new; do v over values~allIndexes; nop; end; do i = 1 to arguments~items; l~append(.SQLLiteralValueExpression~new(values[i])); end; return .SQLFunctionValueExpression~new(name, l)~evaluate(.nil, .SQLNoColumns)
  end

::class SQLGeneralAggregate subclass SQLGeneralNode public
::method init
  expose name argument distinct filter
  use strict arg name, argument, distinct, filter
  self~init:super
::method parts
  expose argument filter
  l = .array~new; if argument \== .nil then l~append(argument); if filter \== .nil then l~append(filter); return l
::method label
  expose name distinct
  return name || distinct
::method bind
  expose name argument
  use strict arg q, sums
  if \sums then .SQLGeneralQuery~wrong(name "cannot stand here"); self~bind:super(q, .false); q~aggregates = .true; self~hasSum = .true; if argument \== .nil then if name == "MIN" | name == "MAX" then do; self~type = argument~type; if self~type~column \== .nil then if wordPos(self~type~column~type, "VARCHAR TEXT") > 0 then q~reader~textSums = .true; end
::method onlyGrouped
  use strict arg signs, reader
::method evaluate
  expose name argument distinct filter
  use strict arg scope
  if scope~sums == .nil then scope~sums = .identityTable~new; else if scope~sums~hasIndex(self) then return scope~sums[self]
  s = .SQLGeneralScope~new(.nil, scope~parent); count = 0; total = 0; best = .nil; seen = .nil; if distinct then seen = .set~new
  do r over scope~group
    s~rows = r; if filter \== .nil then if filter~evaluate(s) \== .true then iterate; if argument == .nil then do; count += 1; iterate; end
    v = argument~evaluate(s); if v == .nil then iterate; if distinct then do; k = sqlGeneralKey(v, argument~type); if seen~hasIndex(k) then iterate; seen~put(k); end; count += 1
    select case name
      when "COUNT" then nop
      when "SUM", "AVG" then do; if \datatype(v~string, "N") then .SQLGeneralQuery~wrong(name "of a value that is no number:" v~string); total += v; end
      when "MIN" then if best == .nil then best = v; else if sqlGeneralCompare(v, "<", best, argument, argument) then best = v
      otherwise if best == .nil then best = v; else if sqlGeneralCompare(v, ">", best, argument, argument) then best = v
    end
  end
  select case name; when "COUNT" then a = count; when "SUM" then a = total; when "AVG" then if count > 0 then a = sqlQuotient(total, count); otherwise a = best; end
  if count = 0 & name \== "COUNT" then a = .nil; scope~sums[self] = a; return a

::class SQLGeneralRowQuery subclass SQLGeneralQueryHolder public      /* (A, B) = (SELECT ...) */
::method evaluate
  use strict arg scope
  r = self~query~rowsFor(scope); if r~items = 0 then return .array~new(self~query~outputNames~items); if r~items > 1 then self~query~reader~wrong("Scalar subquery returned more than one row"); return r[1]

/* ---- windows (dev23): f(...) OVER (PARTITION BY a ORDER BY b ROWS BETWEEN n PRECEDING AND m FOLLOWING) ---- */
::class SQLGeneralWindow subclass SQLGeneralNode public
::constant KNOWN "ROW_NUMBER RANK DENSE_RANK PERCENT_RANK CUME_DIST NTILE LAG LEAD FIRST_VALUE LAST_VALUE COUNT SUM AVG MIN MAX"
::attribute name get
::method init
  expose name arguments parted order frame distinct
  use strict arg name, arguments, distinct, parted, order, frame
  self~init:super; n = arguments~items; low = 0; high = 0; if wordPos(name, "NTILE FIRST_VALUE LAST_VALUE SUM AVG MIN MAX LAG LEAD") > 0 then do; low = 1; high = 1; end; if name == "COUNT" then high = 1; if name == "LAG" | name == "LEAD" then high = 3
  if n < low | n > high then .SQLGeneralQuery~unsupported(name "with" n "arguments"); if distinct then .SQLGeneralQuery~unsupported("DISTINCT in a window")
  if order~items = 0 & wordPos(name, "RANK DENSE_RANK PERCENT_RANK CUME_DIST NTILE LAG LEAD") > 0 then .SQLGeneralQuery~unsupported(name "needs ORDER BY")
::method parts
  expose arguments parted order
  l = arguments~copy; l~appendAll(parted); do o over order; l~append(o[1]); end; return l
::method label
  expose name order frame
  t = name; do o over order; t ||= "," || o[2] || o[3]; end; if frame \== .nil then t ||= frame~makeString("L", ","); return t
::method bind
  expose name arguments
  use strict arg q, sums
  if \sums then .SQLGeneralQuery~wrong(name "OVER cannot stand here"); self~bind:super(q, .true); q~windows~append(self); self~hasSum = .true; if wordPos(name, "LAG LEAD FIRST_VALUE LAST_VALUE MIN MAX") > 0 then self~type = arguments[1]~type
::method evaluate
  use strict arg scope
  return scope~sums[self]
::method work                                /* all rows of the answer -> the value of each, kept in its scope */
  expose name arguments parted order frame
  use strict arg scopes
  parts = .directory~new; list = .array~new
  do s over scopes
    if s~sums == .nil then s~sums = .identityTable~new; k = "K"; do p over parted; k ||= sqlGeneralKey(p~evaluate(s), p~type); end; l = parts[k]; if l == .nil then do; l = .array~new; parts[k] = l; list~append(l); end
    keys = .array~new(order~items); do i = 1 to order~items; keys[i] = order[i][1]~evaluate(s); end; l~append(.array~of(s, keys))
  end
  do o over order; o[4] = o[1]~type; end; sorter = .SQLGeneralSorter~new(order)
  do l over list
    if order~items > 0 then l~stableSortWith(sorter); n = l~items; ends = .array~new(n); starts = .array~new(n); first = 1
    do i = 1 to n; if i < n then if sorter~compare(l[i], l[i + 1]) = 0 then iterate; do j = first to i; starts[j] = first; ends[j] = i; end; first = i + 1; end      /* rows that are equal in the order */
    dense = 0
    if wordPos(name, "COUNT SUM AVG MIN MAX") > 0 then do; self~sumUp(l, starts, ends); iterate; end
    do i = 1 to n
      s = l[i][1]; if starts[i] = i then dense += 1
      select case name
        when "ROW_NUMBER" then v = i
        when "RANK" then v = starts[i]
        when "DENSE_RANK" then v = dense
        when "PERCENT_RANK" then if n = 1 then v = 0; else v = sqlQuotient(starts[i] - 1, n - 1)
        when "CUME_DIST" then v = sqlQuotient(ends[i], n)
        when "NTILE" then do; m = arguments[1]~evaluate(s); if \datatype(m, "W") then .SQLGeneralQuery~wrong("NTILE takes a whole number"); if m < 1 then .SQLGeneralQuery~wrong("NTILE takes a number above zero"); big = n // m; size = n % m; if i <= big * (size + 1) then v = (i - 1) % (size + 1) + 1; else v = big + (i - 1 - big * (size + 1)) % size + 1; end
        when "LAG", "LEAD" then do
          m = 1; if arguments~items > 1 then m = arguments[2]~evaluate(s); if m == .nil then m = "-"; if \datatype(m, "W") then .SQLGeneralQuery~wrong(name "takes a whole number of rows"); if name == "LAG" then m = 0 - m; m = i + m
          if m >= 1 & m <= n then v = arguments[1]~evaluate(l[m][1]); else if arguments~items > 2 then v = arguments[3]~evaluate(s); else v = .nil
        end
        otherwise do; f = self~frameOf(i, n, starts, ends); v = .nil; if f[1] <= f[2] then do; m = f[1]; if name == "LAST_VALUE" then m = f[2]; v = arguments[1]~evaluate(l[m][1]); end; end
      end
      s~sums[self] = v
    end
  end
::method frameOf private                     /* the first and the last row that count for row i */
  expose order frame
  use strict arg i, n, starts, ends
  if frame == .nil then do; if order~items = 0 then return .array~of(1, n); return .array~of(1, ends[i]); end
  rows = frame[1] == "ROWS"; a = self~edge(frame[2], frame[3], i, rows, starts[i], n); b = self~edge(frame[4], frame[5], i, rows, ends[i], n); return .array~of(max(1, a), min(n, b))
::method edge private
  use strict arg how, number, i, rows, peer, n
  select case how
    when "FIRST" then return 1
    when "LAST" then return n
    when "CURRENT" then if rows then return i; else return peer
    when "PRECEDING" then return i - number
    otherwise return i + number
  end
::method sumUp private
  expose name arguments frame
  use strict arg l, starts, ends
  n = l~items; given = .array~new(n); arg = .nil; if arguments~items > 0 then arg = arguments[1]; do i = 1 to n; if arg == .nil then given[i] = 1; else given[i] = arg~evaluate(l[i][1]); end
  from = 1; upto = 0; count = 0; total = 0; best = .nil
  do i = 1 to n
    f = self~frameOf(i, n, starts, ends); if f[1] \= from | f[2] < upto then do; from = f[1]; upto = from - 1; count = 0; total = 0; best = .nil; end      /* a frame that only grows is not summed up anew */
    do j = upto + 1 to f[2]
      v = given[j]; if v == .nil then iterate; count += 1
      select case name
        when "COUNT" then nop
        when "SUM", "AVG" then do; if \datatype(v~string, "N") then .SQLGeneralQuery~wrong(name "of a value that is no number:" v~string); total += v; end
        when "MIN" then if best == .nil then best = v; else if sqlGeneralCompare(v, "<", best, arg, arg) then best = v
        otherwise if best == .nil then best = v; else if sqlGeneralCompare(v, ">", best, arg, arg) then best = v
      end
    end
    upto = max(upto, f[2]); if name == "COUNT" then v = count; else if count = 0 then v = .nil; else select case name; when "SUM" then v = total; when "AVG" then v = sqlQuotient(total, count); otherwise v = best; end
    l[i][1]~sums[self] = v
  end

/* ---- a CHECK of a table ---- */
::class DatabaseCheck public
::attribute text get
::method init
  expose text node
  use strict arg definition, text
  engine = .DatabaseCheckTable~new(definition); sql = .NoSQLServerSQL~new(engine); reader = .SQLGeneralQuery~new(sql, engine); node = reader~conditionOf(text)
  s = .SQLGeneralSource~new("FIRST"); s~table = definition~name; s~alias = ""; query = .SQLGeneralSelect~new; query~reader = reader; s~bind(.SQLGeneralNoNames, reader); query~sources~append(s); query~clause = "WHERE"; node~bind(query, .false)
  if node~hasQuery then reader~unsupported("A subquery cannot stand in a CHECK")
::method holds
  expose node
  use strict arg row
  return node~evaluate(.SQLGeneralScope~new(.array~of(row), .nil)) \== .false
::class DatabaseCheckTable                   /* all that the reader asks of an engine */
::attribute definition get
::method init
  expose definition
  use strict arg definition
::method table
  use strict arg name
  return self
::class DatabaseCheckColumns                 /* a table that is not made yet */
::attribute name get
::attribute columns get
::method init
  expose name columns
  use strict arg name, columns

/* ---- what UPDATE and DELETE ask for each row ---- */
::class SQLGeneralUpdate subclass SQLPredicate public
::attribute table get
::attribute definition get
::attribute failure
::attribute sql
::method init
  expose reader table query definition sets where
  use strict arg reader, target
  table = target[1]; self~failure = .nil; where = .nil; sets = .array~new; self~sql = reader~sql
  query = .SQLGeneralSelect~new; s = .SQLGeneralSource~new("FIRST"); s~table = table; s~alias = target[2]; query~reader = reader; definition = reader~table(table)~definition; s~bind(.SQLGeneralNoNames, reader); query~sources~append(s); query~clause = "WHERE"
::method set
  expose reader query definition sets
  use strict arg names, value
  query~clause = "SET"; columns = .array~new
  do n over names; hit = query~find(n); if hit == .nil then query~noName(n); columns~append(hit[4]); end
  if value~isA(.Array) then do; if value~items \= columns~items then reader~wrong("SET (...) has" columns~items "columns and" value~items "values"); do i = 1 to value~items; value[i]~bind(query, .false); sets~append(.array~of(columns~section(i, 1), value[i])); end; return; end
  value~bind(query, .false); if value~isA(.SQLGeneralRowQuery) then if value~query~outputNames~items \= columns~items then reader~wrong("SET (...) has" columns~items "columns and its query" value~query~outputNames~items)
  sets~append(.array~of(columns, value))
::method where
  expose query where
  use strict arg node
  query~clause = "WHERE"; node~bind(query, .false); where = node
::method evaluate                            /* as the predicate of a DELETE */
  expose where
  use arg row, definition
  if where == .nil then return .true; return where~evaluate(.SQLGeneralScope~new(.array~of(row), .nil))
::method valuesFor                           /* .nil: this row stays */
  use arg row
  values = self~sql~computedRowValues(self, row); if self~failure \== .nil then raise syntax 93.900 array("UPDATE stopped:" self~failure~message, "WRONG", ""); return values
::method rowValues
  expose where sets
  use strict arg row
  s = .SQLGeneralScope~new(.array~of(row), .nil); if where \== .nil then if where~evaluate(s) \== .true then return .nil; out = .table~new
  do x over sets; v = x[2]~evaluate(s); if x[2]~isA(.SQLGeneralRowQuery) then do i = 1 to x[1]~items; out[x[1][i]] = v[i]; end; else out[x[1][1]] = v; end; return out
::class SQLGeneralNoNames                    /* an UPDATE has no WITH around it */
::method cteNamed class
  use strict arg name
  return .nil

/* ---- comparing and telling values apart ---- */
/* By the rules of the predicates above: a column compares by its type, text with CHAR without the blanks at the end, a caseless column without regard to case,
   and anything else as numbers when both are numbers.  Two numbers are always compared as numbers: N > 1.5 for an INTEGER was refused. */
/* dev23: the column, when this expression is a column of texts, or .nil */
::routine sqlTextColumn public
  use strict arg expression, definition
  if \expression~isA(.SQLColumnValueExpression) then return .nil
  signal on syntax; name = expression~reference
  if definition~hasMethod("RESOLVE") then do; x = definition~resolve(name); if x == .nil then return .nil; c = x["column"]; end
  else do; n = definition~canonicalColumn(name~substr(name~lastPos(".") + 1)); if n == .nil then return .nil; c = definition~column(n); end
  if c == .nil then return .nil; if wordPos(c~type, "VARCHAR TEXT") > 0 then return c; return .nil
syntax:
  return .nil
::routine sqlGeneralCompare public
  use strict arg a, op, b, left, right
  if .NoSQLUnicodeSupport~isUnicodeValue(a) | .NoSQLUnicodeSupport~isUnicodeValue(b) then return .NoSQLUnicodeSupport~compare(a, op, b)
  lt = left~type; rt = right~type; a = a~string; b = b~string; numbers = datatype(a, "N") & datatype(b, "N")
  if lt~isText & lt~column \== .nil then numbers = .false; else if rt~isText & rt~column \== .nil & \left~isA(.SQLGeneralArithmetic) & lt~column == .nil then numbers = numbers & \left~isA(.SQLGeneralLiteral)
  if numbers then select case op
    when "=" then return a = b
    when "<>" then return a \= b
    when "<" then return a < b
    when "<=" then return a <= b
    when ">" then return a > b
    otherwise return a >= b
  end
  if lt~column \== .nil then if wordPos(lt~type, "INTEGER DECIMAL") > 0 then return lt~column~compare(a, op, b)          /* says what is wrong with b */
  if lt~fixed | rt~fixed | lt~padded | rt~padded then do; a = a~strip("T"); b = b~strip("T"); end
  if lt~caseless | rt~caseless then do; a = a~upper; b = b~upper; end
  if lt~column \== .nil then if lt~type == "BOOLEAN" then return lt~column~compare(a, op, b)
  select case op
    when "=" then return a == b
    when "<>" then return a \== b
    when "<" then return a << b
    when "<=" then return a <<= b
    when ">" then return a >> b
    otherwise return a >>= b
  end
::routine sqlGeneralOrder public             /* -1, 0 or 1, for ORDER BY */
  use strict arg a, b, type = .nil
  if .NoSQLUnicodeSupport~isUnicodeValue(a) | .NoSQLUnicodeSupport~isUnicodeValue(b) then return .NoSQLUnicodeSupport~compareValues(a, b)
  a = a~string; b = b~string; text = .false; if type \== .nil then text = type~isText
  if \text then if datatype(a, "N") then if datatype(b, "N") then do; if a < b then return -1; if a > b then return 1; return 0; end
  if type \== .nil then do; if type~fixed | type~padded then do; a = a~strip("T"); b = b~strip("T"); end; if type~caseless then do; a = a~upper; b = b~upper; end; end
  if a << b then return -1; if a >> b then return 1; return 0
/* Equal values have the same key */
::routine sqlGeneralKey public
  use strict arg v, type
  if v == .nil then return "N;"; if .NoSQLUnicodeSupport~isUnicodeValue(v) then v = .NoSQLUnicodeSupport~raw(v); else v = v~string
  if \type~isText then if datatype(v, "N") then do; v = v / 1; return "#"v~length":"v; end
  if type~fixed | type~padded then v = v~strip("T"); if type~caseless then v = v~upper; return "T"v~length":"v
::routine sqlGeneralRowKey public
  use strict arg row, types
  k = "K"; do i = 1 to types~items; k ||= sqlGeneralKey(row[i], types[i]); end; return k
/* Values that may be equal have the same key: for finding rows, which are then compared */
::routine sqlGeneralLooseKey public
  use strict arg v
  if .NoSQLUnicodeSupport~isUnicodeValue(v) then v = .NoSQLUnicodeSupport~raw(v); v = v~string; if datatype(v, "N") then do; v = v / 1; return "#"v; end; return "T"v~strip~upper

/* dev18: numbers are worked out with 40 digits in this file, not with the nine of ooRexx.  With nine, SUM over
   99999999.99 gave 100000000, and 100000000000000.01 = 100000000000000.02 was true (REQ-00016815, fault 1). */
::options digits 40

/* A quotient (dev18).  One that comes out even is kept whole.  One that does not is kept with nine significant
   digits, as it always was (1 / 3 is 0.333333333), or with two digits behind the point when it has more than
   seven before it, so that no whole unit is lost. */
::routine sqlQuotient public
  use arg a, b
  numeric digits 40
  q = a / b
  parse upper var q mantissa "E" .
  if mantissa~translate("", "-+.")~space(0)~strip("L", "0")~length < 40 then return q     /* it came out even: the digits did not fill the 40 */
  whole = trunc(abs(q))
  if whole = 0 then keep = 9
  else keep = max(9, whole~length + 2)
  numeric digits keep
  return q + 0

/* dev19: a text in upper case; anything that is no plain text is left as it is. */
::routine sqlUpperText public
  use arg value
  if value == .nil then return value
  if \value~isA(.String) then return value
  return value~upper

/* dev19: is the expression a caseless column, or has it one inside (NAME || 'x', UPPER(NAME))? */
::routine sqlCaselessExpression public
  use arg expression, definition
  if expression~isA(.SQLConcatValueExpression) then return sqlCaselessExpression(expression~left, definition) | sqlCaselessExpression(expression~right, definition)
  if expression~isA(.SQLCastValueExpression) then return sqlCaselessExpression(expression~child, definition)
  if expression~isA(.SQLFunctionValueExpression) then do
    do a over expression~arguments
      if sqlCaselessExpression(a, definition) then return .true
    end
    return .false
  end
  if \expression~isA(.SQLColumnValueExpression) then return .false
  signal on syntax name no
  name = expression~reference
  if definition~hasMethod("RESOLVE") then do
    resolved = definition~resolve(name)
    if resolved == .nil then return .false
    return resolved["column"]~caseless == .true
  end
  c = definition~canonicalColumn(name~substr(name~lastPos(".") + 1))
  if c == .nil then return .false
  return definition~column(c)~caseless == .true
no:
  return .false

