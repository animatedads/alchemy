#!/usr/bin/env rexx
/*============================================================================*/
/* rexx2plan42.rex -- OORexx source -> Plan42 spec                            */
/* Ouroboros leg 3                                                            */
/*                                                                            */
/* Uses Rexx Parser 0.6 (Josep Maria Blasco, Apache 2.0)                     */
/* Bundled in tools/rexx-parser-0.6/                                         */
/*                                                                            */
/* Usage:                                                                     */
/*   rexx rexx2plan42.rex <source.cls|rex> [--out spec.json] [--module Name] */
/*   rexx rexx2plan42.rex <source.cls|rex> [--out spec.json] [--unicode]     */
/*                                                                            */
/* API facts (from Rexx.Parser.cls source):                                  */
/*   .Rexx.Parser~new(name, source, options)                                 */
/*   parser~package              -> Rexx.Package                             */
/*   pkg~classes                 -> StringTable  (public+private union)      */
/*   pkg~routines                -> StringTable  (public+private union)      */
/*   pkg~publicClasses           -> StringTable                              */
/*   pkg~prolog                  -> Code.Body                                */
/*   pkg~directives              -> Array of all directives                  */
/*   Rexx.Class~name~value       -> class name string                        */
/*   Rexx.Class~instanceMethods  -> StringTable of Rexx.Method               */
/*   Rexx.Class~classMethods     -> StringTable of Rexx.Method               */
/*   Rexx.Method~name            -> method name (already uppercased String)  */
/*   Rexx.Method~directive~isClassMethod -> boolean                          */
/*   Rexx.Method~directive~isPrivate     -> boolean                          */
/*   Rexx.Method~directive~isProtected   -> boolean                          */
/*   Rexx.Method~body            -> Code.Body                                */
/*   Rexx.Routine~name~value     -> routine name string                      */
/*   Rexx.Routine~body           -> Code.Body                                */
/*   Code.Body~instructions      -> Array of instructions                    */
/*   Code.Body~signature         -> Use.Arg.Instruction or .Nil              */
/*   Code.Body~exposed           -> Set of exposed var names                 */
/*   Code.Body~locals            -> StringTable of local vars                */
/*   Use.Arg.Instruction~arguments -> Array of argument elements             */
/*   Assignment.Instruction~symbol     -> LHS symbol element                 */
/*   Assignment.Instruction~expression -> RHS expression                     */
/*   Iterative.Clause~collection -> DO OVER collection expression            */
/*   Iterative.Clause~item       -> DO OVER item variable                    */
/*   Constant.Directive~value    -> value element                            */
/*============================================================================*/

parse arg cmdLine
signal on syntax name CrashOut

/*  Locate this script so we can find the parser  */
myDir = FileSpec('Location', .context~package~name)

/*  CLI  */
srcFile  = ''
outFile  = ''
modName  = ''
doUnicode = 0

words = cmdLine~makeArray(' ')
i = 1
do while i <= words~items
  tok = strip(words~at(i))
  select
    when tok = '--out'     then do; i=i+1; outFile   = strip(words~at(i)); end
    when tok = '--module'  then do; i=i+1; modName   = strip(words~at(i)); end
    when tok = '--unicode' then doUnicode = 1
    when tok \= ''         then srcFile = tok
    otherwise nop
  end
  i = i + 1
end

if srcFile = '' then do
  say 'Usage: rexx rexx2plan42.rex <source> [--out spec.json]',
      '[--module Name] [--unicode]'
  exit 1
end

/*  Verify inputs  */
parserEntry = myDir'rexx-parser-0.6/bin/Rexx.Parser.cls'

if \SysFileExists(srcFile)    then call Fatal 'source not found: '||srcFile
if \SysFileExists(parserEntry) then call Fatal 'Rexx Parser not found: '||parserEntry

/*  Load parser  */
call rxFuncAdd 'SysLoadFuncs', 'REXXUTIL', 'SysLoadFuncs'
call SysLoadFuncs

/* Parser options */
options = .Array~new
if doUnicode then do
  options~append(.Array~of('UNICODE', 1))
end

/* Parse the source */
parser  = .Rexx.Parser~new(srcFile, .Nil, options)
pkg     = parser~package

/*  Module name  */
if modName = '' then do
  modName = FileSpec('Name', srcFile)
  dot = lastpos('.', modName)
  if dot > 1 then modName = left(modName, dot-1)
end

/*  Build Plan42 spec nodes  */
nodes = .Array~new

/* Pass 1: ::CONSTANT directives in the package directives list */
do dir over pkg~directives
  if dir~isA(.Constant.Directive) then do
    if \dir~isA(.Class.Directive) then   /* skip class-level constants */
      call EmitConstant dir, nodes
  end
end

/* Pass 2: prolog-level assignments that look like constants (ALL_CAPS = val) */
call WalkPrologForConsts pkg~prolog, nodes

/* Pass 3: top-level routines */
do rtnName over pkg~routines~allIndexes
  rtn = pkg~routines~at(rtnName)
  call EmitRoutine rtn~name~value, rtn~body, 'routine', nodes
end

/* Pass 4: classes with their methods */
do clsName over pkg~classes~allIndexes
  cls     = pkg~classes~at(clsName)
  clsNode = EmitClassNode(cls, nodes)
end

/*  Build top-level spec  */
spec = .Directory~new
spec['module']          = modName
spec['version']         = '1.0'
spec['source_language'] = 'oorexx'
spec['generator']       = 'rexx2plan42.rex'
spec['nodes']           = nodes

/*  Emit  */
json = .Json~toJSON(spec, .true)

if outFile \= '' then do
  out = .Stream~new(outFile)
  call out~open 'WRITE REPLACE'
  call out~charout json
  call out~close
  say '[rexx2plan42]' modName'->' outFile '('nodes~items 'nodes)'
end
else
  say json

exit 0

/*============================================================================*/
/* EmitConstant -- ::CONSTANT directive -> Plan42 const node                 */
/*============================================================================*/
EmitConstant: procedure expose nodes
  use arg dir, nodes
  n = .Directory~new
  n['op']   = 'const'
  n['name'] = dir~name~value
  /* value element: may be string, number or symbol */
  val = dir~value
  if val \= .Nil then
    n['value'] = .Directory~of('op','literal','value',val~value)
  nodes~append(n)
  return

/*============================================================================*/
/* WalkPrologForConsts -- assignments that look like CONSTANTS in prolog      */
/*============================================================================*/
WalkPrologForConsts: procedure expose nodes
  use arg body, nodes
  if body = .Nil then return
  do inst over body~instructions
    if inst~isA(.Assignment.Instruction) then do
      sym = inst~symbol~value
      /* ALL_CAPS heuristic: no lowercase letters */
      if sym = translate(sym) & sym \= '' then do
        n = .Directory~new
        n['op']   = 'const'
        n['name'] = sym
        /* Represent rhs as a raw impl node since full expr walk is future work */
        rhs = .Directory~new
        rhs['op']     = 'impl'
        rhs['name']   = 'raw.oorexx'
        rhs['source'] = 'oorexx'
        n['value'] = rhs
        nodes~append(n)
      end
    end
  end
  return

/*============================================================================*/
/* EmitRoutine -- build a Plan42 routine node                                 */
/*============================================================================*/
EmitRoutine: procedure expose nodes
  use arg name, body, kind, nodes
  n = .Directory~new
  n['op']   = kind
  n['name'] = name

  /* Extract parameters from USE ARG signature */
  params = ExtractParams(body)
  n['params'] = params

  /* Body: walk instructions for known Plan42 patterns */
  bodyNodes = WalkBody(body)
  n['body'] = bodyNodes

  nodes~append(n)
  return

/*============================================================================*/
/* EmitClassNode -- build class + method nodes                                */
/*============================================================================*/
EmitClassNode: procedure expose nodes
  use arg cls, nodes

  clsNode = .Directory~new
  clsNode['op']   = 'class'
  clsNode['name'] = cls~name~value
  methods = .Array~new

  /* Instance methods */
  do methName over cls~instanceMethods~allIndexes
    m    = cls~instanceMethods~at(methName)
    mNode = BuildMethodNode(methName, m, 0)
    methods~append(mNode)
  end

  /* Class methods */
  do methName over cls~classMethods~allIndexes
    m     = cls~classMethods~at(methName)
    mNode = BuildMethodNode(methName, m, 1)
    methods~append(mNode)
  end

  clsNode['methods'] = methods
  nodes~append(clsNode)
  return

/*============================================================================*/
/* BuildMethodNode                                                            */
/*============================================================================*/
BuildMethodNode: procedure
  use arg name, m, isClass
  mNode = .Directory~new
  mNode['op']        = 'method'
  mNode['name']      = name
  mNode['class_method'] = isClass
  dir = m~directive
  mNode['is_private']   = dir~isPrivate
  mNode['is_protected'] = dir~isProtected
  mNode['is_abstract']  = dir~isAbstract
  /* params from USE ARG */
  mNode['params'] = ExtractParams(m~body)
  mNode['body']   = WalkBody(m~body)
  return mNode

/*============================================================================*/
/* ExtractParams -- pull USE ARG / USE STRICT ARG parameter names from body  */
/*============================================================================*/
ExtractParams: procedure
  use arg body
  params = .Array~new
  if body = .Nil then return params
  sig = body~signature      /* Code.Body~signature: USE ARG or .Nil */
  if sig = .Nil then return params
  /* Use.Arg.Instruction~arguments -> Array of argument elements */
  do arg over sig~arguments
    if arg \= .Nil then
      params~append(arg~value)   /* arg~value = variable name string */
  end
  return params

/*============================================================================*/
/* WalkBody -- translate instructions to Plan42 statement nodes               */
/* Conservative: known patterns become real nodes, rest become impl blocks    */
/*============================================================================*/
WalkBody: procedure
  use arg body
  stmts = .Array~new
  if body = .Nil then return stmts
  if body~isEmpty then return stmts

  do inst over body~instructions
    n = TranslateInstruction(inst)
    if n \= .Nil then stmts~append(n)
  end
  return stmts

/*============================================================================*/
/* TranslateInstruction -- one instruction -> Plan42 node or .Nil            */
/*============================================================================*/
TranslateInstruction: procedure
  use arg inst
  select
    /* ASSIGNMENT: sym = expr */
    when inst~isA(.Assignment.Instruction) then do
      n = .Directory~new
      n['op']   = 'assign'
      n['name'] = inst~symbol~value
      n['value'] = RawExprNode(inst~expression)
      return n
    end

    /* SAY -> output */
    when inst~isA(.Say.Instruction) then do
      n = .Directory~new
      n['op']   = 'output'
      n['value'] = RawExprNode(inst~expression)
      return n
    end

    /* RETURN */
    when inst~isA(.Return.Instruction) then do
      n = .Directory~new
      n['op'] = 'return'
      if inst~expression \= .Nil then
        n['value'] = RawExprNode(inst~expression)
      return n
    end

    /* IF */
    when inst~isA(.If.Clause) then do
      n = .Directory~new
      n['op'] = 'if'
      n['cond'] = RawExprNode(inst~expressions[1])
      return n
    end

    /* DO OVER (for_each) */
    when inst~isA(.Do.Over.Clause) then do
      n = .Directory~new
      n['op']  = 'for_each'
      n['var'] = inst~item~value
      n['in']  = RawExprNode(inst~collection)
      return n
    end

    /* DO controlled (for_range): DO i = 1 TO n */
    when inst~isA(.Do.Controlled.Clause) then do
      n = .Directory~new
      n['op']    = 'for_range'
      n['var']   = inst~control~value
      if inst~expri \= .Nil then n['from'] = RawExprNode(inst~expri)
      if inst~exprt \= .Nil then n['to']   = RawExprNode(inst~exprt)
      if inst~exprb \= .Nil then n['by']   = RawExprNode(inst~exprb)
      return n
    end

    /* RAISE -> raise */
    when inst~isA(.Raise.Instruction) then do
      n = .Directory~new
      n['op'] = 'raise'
      return n
    end

    /* ITERATE -> continue */
    when inst~isA(.Iterate.Instruction) then do
      n = .Directory~new
      n['op'] = 'continue'
      return n
    end

    /* LEAVE -> break */
    when inst~isA(.Leave.Instruction) then do
      n = .Directory~new
      n['op'] = 'break'
      return n
    end

    /* Implicit exit, NOP, labels: skip */
    when inst~isA(.Implicit.Exit.Instruction) then return .Nil
    when inst~isA(.Nop.Instruction)           then return .Nil
    when inst~isA(.Label.Clause)              then return .Nil
    when inst~isA(.Expose.Instruction)        then return .Nil

    /* Everything else: preserve as OORexx impl block */
    otherwise do
      n = .Directory~new
      n['op']     = 'impl_use'
      n['name']   = 'raw.oorexx'
      return n
    end
  end

/*============================================================================*/
/* RawExprNode -- wrap an expression as a Plan42 node                        */
/* Full expression walking is future work; for now emit impl for anything     */
/* more complex than a simple literal or variable reference.                  */
/*============================================================================*/
RawExprNode: procedure
  use arg expr
  if expr = .Nil then return .Nil
  /* Simple literal string/number -> literal node */
  if expr~isA(.String.Expression) then do
    n = .Directory~new
    n['op']    = 'literal'
    n['value'] = expr~value
    return n
  end
  /* Simple variable reference -> var node */
  if expr~isA(.Symbol.Expression) then do
    n = .Directory~new
    n['op']   = 'var'
    n['name'] = expr~value
    return n
  end
  /* Anything else: raw impl placeholder */
  n = .Directory~new
  n['op']     = 'impl'
  n['name']   = 'raw.oorexx'
  n['source'] = 'oorexx'
  return n

/*============================================================================*/
/* Fatal -- print error and exit                                              */
/*============================================================================*/
Fatal: procedure
  use arg msg
  say '[rexx2plan42] error:' msg
  exit 1

CrashOut:
  condObj = condition('O')
  if condObj \= .Nil then
    say '[rexx2plan42] syntax:' condObj~message
  else
    say '[rexx2plan42] syntax error'
  exit 1

::requires 'json.cls'
::requires 'rexx-parser-0.6/bin/Rexx.Parser.cls'
