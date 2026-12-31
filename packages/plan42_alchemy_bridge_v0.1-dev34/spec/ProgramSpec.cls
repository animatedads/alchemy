/* ProgramSpec.cls
   Language-independent program description format.
   A program is described as a tree of nodes in JSON.
   A generator walks the tree and emits idiomatic code
   for any target language.

   "Code written by hand is bad code.
    Code written by AI by hand is worse code."

   The spec is the canonical form.
   The generator is what makes it a program.
   The verifier is what makes it correct.

   CONSTRUCT OPERATORS (the vocabulary):

   DATA
     declare   name, type?, value?
     assign    target, expr
     const     name, value

   EXPRESSIONS
     add sub mul div mod    left, right
     eq neq lt gt lte gte   left, right
     and or not              left, right?
     concat                  args[]
     index                   collection, key
     call                    routine, args[]
     method                  on, name, args[]
     new                     class, args[]
     nil
     literal                 value

   CONTROL
     if         cond, then[], else[]?
     select     expr, cases[], otherwise[]?
     while      cond, body[]
     until      cond, body[]
     for_each   item, in, body[]
     for_range  var, from, to, step?, body[]
     break
     continue
     return     expr?

   I/O
     output     expr
     input      name
     read_file  path
     write_file path, content

   STRUCTURE
     routine    name, params[], body[]
     class      name, parent?, methods[], attributes[]
     method     name, params[], body[], flags[]?
     module     name, requires[], body[]

   ERROR
     try        body[], catches[]
     catch      condition, body[]
     raise      condition, message?

   JSON wire format:
   {
     "spec": "1.0",
     "module": "CorrectionLookup",
     "nodes": [
       {
         "op": "routine",
         "name": "findBestMatch",
         "params": ["lang", "enWord", "ctx"],
         "body": [
           {"op": "declare", "name": "key",
            "value": {"op": "concat", "args": ["lang", {"op":"literal","value":"."},"enWord"]}},
           {"op": "assign",  "target": "candidates",
            "value": {"op": "method", "on": "_entries", "name": "at", "args": ["key"]}},
           {"op": "if",
            "cond": {"op": "eq", "left": "candidates", "right": {"op": "nil"}},
            "then": [{"op": "return", "value": {"op": "nil"}}]},
           {"op": "return", "value": "candidates"}
         ]
       }
     ]
   }
*/

/* ================================================================== */
/* ProgramSpec -- loads and holds the language-independent description */
/* ================================================================== */
::class ProgramSpec public

::method init
  expose _container _spec _nodes
  use arg container
  self~init:super
  _container = container
  _spec      = .nil
  _nodes     = .Array~new

::method loadFile
  expose _container _spec _nodes
  use arg path
  if stream(path,'c','query exists') = '' then return .false
  signal on syntax name ParseErr
  _spec  = .json~fromJsonFile(path)
  _nodes = _spec~at('nodes')
  if _nodes = .nil then _nodes = .Array~new
  return .true
ParseErr:
  signal off syntax
  say '[ProgramSpec] JSON parse failed -- condition:' condition('C') condition('D')
  return .false

::method loadJson
  expose _spec _nodes
  use arg jsonStr
  signal on syntax name ParseErr
  _spec  = .json~new~fromJson(jsonStr)
  _nodes = _spec~at('nodes')
  if _nodes = .nil then _nodes = .Array~new
  return .true
ParseErr:
  signal off syntax
  return .false

::method nodes
  expose _nodes
  return _nodes

::method name
  expose _spec
  if _spec = .nil then return ''
  return _spec~at('module')

::method moduleName
  expose _spec
  if _spec = .nil then return 'unnamed'
  n = _spec~at('module')
  if n = .nil then return 'unnamed'
  return n

::method preferredCliArgs
  /* Return the preferred.cli.parse arguments Directory from the spec.  */
  /* Used by emitEntryPoint to populate argparse defaults.              */
  expose _spec
  if _spec = .nil then return .nil
  prefs = _spec~at('preferreds')
  if prefs = .nil then return .nil
  cli = prefs~at('preferred.cli.parse')
  if cli = .nil then return .nil
  return cli~at('arguments')

::method routineParams
  /* Return the params array of the named routine, or .nil if not found */
  expose _nodes
  use arg routineName
  routineName = translate(strip(routineName))
  do i = 1 to _nodes~items
    node = _nodes~at(i)
    if node = .nil then iterate
    if translate(node~at('op')) \= 'ROUTINE' then iterate
    if translate(node~at('name')) = routineName then
      return node~at('params')
  end
  return .nil


/* ================================================================== */
/* CodeGenerator -- abstract base                                      */
/* Subclasses override emit* methods for each construct operator.     */
/* ================================================================== */
/* dev14 (Claude (Opus 5.5), on Tom Dyer's decision of 19 Dec 2026): the
   in-process generators that stood here (CodeGenerator, OORexxGenerator,
   PythonGenerator, BashGenerator, the Impl-aware and Preferred-aware
   generators, PyNodes.cls, RustNodes.cls) are retired.  They printed wrong
   answers on 5 of 10 conformance cases.  tools/plan42c.py generates every
   target.  GeneratorFactory stays so that registrations such as runner.rex's
   'specGenerator' still load, but it refuses to produce a generator. */
::class GeneratorFactory public

::method forLanguage class
  use arg lang, container
  raise syntax 98.900 array('Plan42 in-process generator retired (dev14); use tools/plan42c.py --target' lang)

::requires 'json.cls'
::requires 'preferred/PreferredModule.cls'
