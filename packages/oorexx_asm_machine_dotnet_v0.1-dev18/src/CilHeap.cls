/* CilHeap.cls - the managed heap of the .NET flavour: objects by number, not bytes at addresses.
 *
 * Architecture: Tom Dyer.  Code: Claude (Fable 5.2).
 *
 * An object reference is not an address, so the heap is a module of its own and not an AsmMemory.  It is an AsmModule:
 * every change goes through set() and lands on the tape, so a step back also takes back an object that the step made.
 *
 *   NEXT        the number the next object gets
 *   O.n         the CilObject with number n: what it is and how long; it never changes
 *   E.n.i       element i of array n; a key that is not there is an element that still has the value it was made with
 *   LIT.token   the object of a string literal, so that the same literal is the same object (III.4.16 ldstr)
 *   F.n.key     a field of object n; key is Class::name of the class that declares it (dev4)
 *   S.key       a static field (dev4)
 *   V.n         the value in box n (dev4)
 *
 * Nothing is collected in dev1: an object stays.  A step back removes it.
 */
::requires "CilCore.cls"
::options digits 45

::class CilObject public
::constant module_version "0.1-dev1"
::constant module_lastChanged "2026-12-30"
::attribute type get                       /* "string"; an array as "int32[]"; an object as "class Name"; a box as "box int32" */
::attribute length get                     /* elements of an array; UTF-16 code units of a string */
::attribute text get                       /* of a string, as UTF-8 */
::method init
  expose type length text
  use arg type,length,text=""
::method elementType
  expose type
  if type~right(2)\=="[]" then return ""
  return type~left(type~length-2)

::class CilHeap public subclass AsmModule
::constant module_version "0.1-dev13"
::constant module_lastChanged "2026-12-31"
::method init
  self~init:super("the managed heap")
  self~set("NEXT",1)
::method count                             /* objects that exist */
  return self~at("NEXT")-1
::method object                            /* -> CilObject, or .nil */
  use arg n
  return self~at("O."n)
::method allocate
  use arg o
  n=self~at("NEXT")
  self~set("O."n,o); self~set("NEXT",n+1)
  return n
::method newString                         /* -> the number of a new string object */
  use arg text
  return self~allocate(.CilObject~new("string",cilUtf16Length(text),text))
::method literal                           /* the object of a string literal: made at its first use */
  use arg token,text
  n=self~at("LIT."token)
  if n\==.nil then return n
  n=self~newString(text)
  self~set("LIT."token,n)
  return n
::method newArray
  use arg elementType,length
  return self~allocate(.CilObject~new(elementType"[]",length))
::method newObject                         /* an object of a class: its fields are the zero of their types until they are stored */
  use arg className
  return self~allocate(.CilObject~new("class" className,0))
::method newBox                            /* a value of a primitive type as an object (III.4.1 box) */
  use arg type,value
  n=self~allocate(.CilObject~new("box" type,0))
  self~set("V."n,value)
  return n
::method boxed
  use arg n
  return self~at("V."n)
::method field                             /* -> CilValue, or .nil when the type has no zero here */
  use arg n,key,type
  v=self~at("F."n"."key)
  if v\==.nil then return v
  return cilZero(type)
::method setField
  use arg n,key,value
  self~set("F."n"."key,value)
::method static
  use arg key,type
  v=self~at("S."key)
  if v\==.nil then return v
  return cilZero(type)
::method setStatic
  use arg key,value
  self~set("S."key,value)
::method element                           /* -> CilValue */
  use arg n,i
  v=self~at("E."n"."i)
  if v\==.nil then return v
  return cilZero(self~object(n)~elementType)
::method setElement
  use arg n,i,value
  self~set("E."n"."i,value)
::method describe                          /* an object for a person */
  use arg n
  if n=0 then return "null"
  o=self~object(n)
  if o==.nil then return "object" n "(gone)"
  if o~type=="string" then return '"'o~text'"'
  if o~type=="class System.RuntimeType" then return "the type object of" o~text      /* dev13 */
  if o~type~left(6)=="class " then return "an object of" o~type~substr(7)
  if o~type~left(4)=="box " then return "a boxed" o~type~substr(5) self~at("V."n)~v
  return o~type "of" o~length
