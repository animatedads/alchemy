/* CilDataTable.cls - oorexx_asm_machine_dotnet v0.1-dev21
 *
 * System.Data.DataTable, DataColumn, DataRow, DataSet and their collections, as far as programs that read a database use
 * them.  No database is needed: a program can fill a table by hand.  SqlDataAdapter.Fill, DataTable.Load and
 * SqlDataReader.GetSchemaTable (CilSqlClient.cls) make their tables with the methods at the end.
 *
 * Every text and rule was read from .NET 8 (tests/assemblies/csharp35.cs, csharp37.cs); the rest is refused by name.
 * All of it is state of the heap: a step back takes a row out again.
 *
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6).
 */
::requires "CilCore.cls"
::requires "CilDecimal.cls"
::requires "CilTypes.cls"
::requires "CilCollections.cls"
::options digits 45

::class CilDataTables public
::constant module_version "0.1-dev21"
::constant module_lastChanged "2026-12-31"
::method init
  expose env
  use arg env

/* ---- objects of the heap ---- */
::method heap
  expose env
  return env~cpu~heap
::method new
  use arg name
  return .CilValue~new("O",self~heap~newObject("System.Data."name))
::method put
  use arg this,name,value
  self~heap~setField(this~v,"DT::"name,value)
::method got
  use arg this,name,default=.nil
  v=self~heap~at("F."this~v".DT::"name)
  if v==.nil then return default
  return v
::method str
  use arg text
  return .CilValue~new("O",self~heap~newString(text))
::method int
  use arg n
  return .CilValue~new("I4",n)
::method null
  return .CilValue~new("O",0)
::method dbNull                            /* the one object DBNull.Value, as CilSqlClient has it */
  n=self~heap~at("SQL.DBNULL")
  if n==.nil then do
    n=self~heap~newObject("System.DBNull")
    self~heap~set("SQL.DBNULL",n)
  end
  return .CilValue~new("O",n)
::method no
  use arg o,why="Modelled: DataTable (TableName, Columns, Rows, NewRow, Clear, Load, AcceptChanges), DataColumn (ColumnName, DataType, Ordinal, AllowDBNull, Table), DataRow (the indexers, IsNull, ItemArray, RowState, Table, Delete of an added row), DataSet (Tables, DataSetName) and their collections."
  call fault "NOT_MODELLED","the method" o~signature "of System.Data",why
::method raise
  expose env
  use arg type,m
  env~cpu~throw("System."type,m,m)
::method bad
  use arg m
  self~raise("ArgumentException",m)
::method outside
  use arg m
  self~raise("IndexOutOfRangeException",m)
::method enumerate                         /* references -> an enumerator over an array of them */
  expose env
  use arg o,type,items
  a=self~heap~newArray("class System.Data."type,items~items)
  do k=1 to items~items; self~heap~setElement(a,k-1,items[k]); end
  return .CilCollections~new(env)~arrayEnumerate(o,.array~of(.CilValue~new("O",a)))

/* ---- the calls ---- */
::method serve
  expose env
  use arg o,args
  parse value o~name with "::" member
  key=member"("o~paramTypes~toString("L",",")")"
  if member==".ctor" then do
    parse value o~name with "System.Data." made "::"
    return self~made(o,made,key,args)
  end
  t=args[1]
  if t~kind\=="O" then self~no(o)
  if t~v=0 then env~cpu~throw("System.NullReferenceException","the object of" o~signature "is null")
  type=self~heap~object(t~v)~type~substr(19)         /* behind "class System.Data." */
  if key=="Dispose()" then return .nil
  select case type
    when "DataTable" then return self~table(o,t,member,key,args)
    when "DataColumnCollection" then return self~columns(o,t,member,key,args)
    when "DataRowCollection" then return self~rows(o,t,member,key,args)
    when "DataRow" then return self~row(o,t,member,key,args)
    when "DataColumn" then return self~column(o,t,member,key,args)
    when "DataSet" then return self~set(o,t,member,key,args)
    when "DataTableCollection" then return self~tables(o,t,member,key,args)
    otherwise self~no(o)
  end
::method made
  expose env
  use arg o,type,key,args
  t=args[1]
  select
    when type=="DataTable" then do
      if key\==".ctor()" & key\==".ctor(string)" then self~no(o)
      name=""; if args~items=2 then name=env~textOf(args[2])
      self~startTable(t,name)
    end
    when type=="DataSet" then do
      if key\==".ctor()" & key\==".ctor(string)" then self~no(o)
      name="NewDataSet"; if args~items=2 then name=env~textOf(args[2])
      self~put(t,"name",name); self~put(t,"tables",.array~new)
    end
    when type=="DataColumn" then do
      if wordpos(key~changeStr(" ","_"),".ctor() .ctor(string) .ctor(string,class_System.Type)")=0 then self~no(o)
      name=""; if args~items>1 then name=env~textOf(args[2])
      kind="string"; if args~items>2 then kind=self~typeOf(o,args[3])
      self~startColumn(t,name,kind)
    end
    otherwise self~no(o)
  end
  return .nil
::method startTable
  use arg t,name
  self~put(t,"name",name); self~put(t,"columns",.array~new); self~put(t,"rows",.array~new)
::method startColumn
  use arg k,name,kind
  self~put(k,"name",name); self~put(k,"type",kind); self~put(k,"nullable",.true)
::method typeOf private
  expose env
  use arg o,ref
  type=.CilTypes~new(env)~typeName(o,ref)
  known="string object bool int8 int16 int32 int64 uint8 uint16 uint32 uint64 float32 float64 char System.Decimal System.DateTime System.Guid System.TimeSpan"
  if wordpos(type~changeStr("valuetype ",""),known)=0 then self~no(o,"A column of the type" type "is not modelled.")
  return type
::method shown                             /* the text of such an object: its name; .nil for those that show their type */
  use arg t
  type=self~heap~object(t~v)~type
  if wordpos(type~substr(19),"DataTable DataColumn")>0 then return self~got(t,"name")
  return .nil

/* ---- DataTable ---- */
::method table
  expose env
  use arg o,t,member,key,args
  select
    when key=="get_TableName()" | key=="ToString()" then return self~str(self~got(t,"name"))
    when key=="set_TableName(string)" then do
      if self~got(t,"set")\==.nil then self~no(o,"A new name for a table that is in a DataSet is not modelled.")
      self~put(t,"name",env~textOf(args[2]))
    end
    when key=="get_Columns()" then return self~part(t,"DataColumnCollection")
    when key=="get_Rows()" then return self~part(t,"DataRowCollection")
    when key=="NewRow()" then do
      self~plainColumns(o,t)
      r=self~new("DataRow")
      self~put(r,"table",t); self~put(r,"state",1)
      return r
    end
    when key=="Clear()" then self~emptyRows(t)
    when key=="AcceptChanges()" then do r over self~got(t,"rows"); self~put(r,"state",2); end
    when key=="Load(class System.Data.IDataReader)" then do
      if args[2]~kind\=="O" then self~no(o)
      if args[2]~v=0 then self~no(o,"Load of a null reader is not modelled.")
      if \env~sqlType(self~heap~object(args[2]~v)~type~substr(7)) then self~no(o,"Load takes the reader of SqlClient.")
      env~sql(o)~load(o,args[2],t,self)
    end
    otherwise self~no(o)
  end
  return .nil
::method part private                      /* Columns, Rows, Tables: one object for each table */
  use arg t,type
  n=self~got(t,type)
  if n==.nil then do
    n=self~new(type); self~put(n,"of",t); self~put(t,type,n)
  end
  return n
::method emptyRows
  use arg t
  do r over self~got(t,"rows"); self~put(r,"state",1); end
  self~put(t,"rows",.array~new)
::method plainColumns private
  use arg o,t
  do k over self~got(t,"columns")
    if self~got(k,"identity",.false) then self~no(o,"A new row in a table with a column that counts by itself is not modelled.")
  end

/* ---- DataColumnCollection, DataColumn ---- */
::method columns
  expose env
  use arg o,c,member,key,args
  t=self~got(c,"of"); list=self~got(t,"columns")
  select
    when key=="get_Count()" then return self~int(list~items)
    when key=="GetEnumerator()" then return self~enumerate(o,"DataColumn",list)
    when key=="get_Item(int32)" then return self~columnAt(list,args[2]~v)
    when key=="get_Item(string)" then do
      n=self~find(o,list,env~textOf(args[2]))
      if n=0 then return self~null
      return list[n]
    end
    when key=="Contains(string)" then return self~int(self~find(o,list,env~textOf(args[2]))>0)
    when key=="IndexOf(string)" then return self~int(self~find(o,list,env~textOf(args[2]))-1)
    when key=="IndexOf(class System.Data.DataColumn)" then return self~int(self~place(list,args[2])-1)
    when member=="Add" then do
      if key=="Add(class System.Data.DataColumn)" then do
        k=args[2]
        if k~v=0 then self~no(o)
        if self~got(k,"table")\==.nil then self~no(o,"Adding a column that is in a table is not modelled.")
        self~join(o,t,k)
        return .nil
      end
      name=""; type="string"
      if args~items>1 then name=env~textOf(args[2])
      if args~items>2 then do
        if key\=="Add(string,class System.Type)" then self~no(o)
        type=self~typeOf(o,args[3])
      end
      return self~addColumn(o,t,name,type)
    end
    otherwise self~no(o)
  end
::method columnAt
  use arg list,n
  if n<0 | n>=list~items then self~outside("Cannot find column" n".")
  return list[n+1]
::method place private                     /* where an object stands in a list; 0: it is not there */
  use arg list,ref
  do n=1 to list~items; if list[n]~v=ref~v then return n; end
  return 0
::method find                              /* a name -> the place of the column, 0: none.  As written first, then without case when only one fits */
  use arg o,list,name,quiet=.false
  hits=0; at=0
  do n=1 to list~items
    x=self~got(list[n],"name")
    if x==name then return n
    if x~caselessEquals(name) then do; hits=hits+1; at=n; end
  end
  if hits>1 then do
    if quiet then return 0
    self~bad("The given name '"name"' matches at least two names in the collection object with different cases, but does not match either of them with the same case.")
  end
  return at
::method addColumn
  use arg o,t,name,type
  k=self~new("DataColumn")
  self~startColumn(k,name,type)
  self~join(o,t,k)
  return k
::method join private
  use arg o,t,k
  list=self~got(t,"columns"); name=self~got(k,"name")
  if name=="" then do
    do n=1 until self~find(o,list,"Column"n,.true)=0; end
    name="Column"n; self~put(k,"name",name)
  end
  do other over list
    if self~got(other,"name")==name then self~raise("Data.DuplicateNameException","A column named '"name"' already belongs to this DataTable.")
  end
  if \self~got(k,"nullable") then if self~got(t,"rows")~items>0 then self~no(o,"A new column that takes no null in a table with rows is not modelled.")
  self~put(k,"table",t)
  self~put(t,"columns",list~copy~~append(k))
::method column
  expose env
  use arg o,k,member,key,args
  t=self~got(k,"table")
  select
    when key=="get_ColumnName()" | key=="ToString()" then return self~str(self~got(k,"name"))
    when key=="set_ColumnName(string)" then do
      name=env~textOf(args[2])
      if name=="" then self~no(o,"A column without a name is not modelled.")
      if t\==.nil then do other over self~got(t,"columns")
        if other~v\=k~v then if self~got(other,"name")~caselessEquals(name) then self~no(o,"The name of another column is not modelled.")
      end
      self~put(k,"name",name)
    end
    when key=="get_DataType()" then return .CilTypes~new(env)~typeObject(self~got(k,"type"))
    when key=="get_Ordinal()" then do
      if t==.nil then return self~int(-1)
      return self~int(self~place(self~got(t,"columns"),k)-1)
    end
    when key=="get_AllowDBNull()" then do
      n=self~got(k,"nullable")
      return self~int(n)
    end
    when key=="set_AllowDBNull(bool)" then do
      if t\==.nil then if self~got(t,"rows")~items>0 then self~no(o,"AllowDBNull of a table with rows is not modelled.")
      self~put(k,"nullable",args[2]~v\=0)
    end
    when key=="get_AutoIncrement()" then return self~int(self~got(k,"identity",.false))
    when key=="get_ReadOnly()" | key=="get_Unique()" then return self~int(0)
    when key=="get_MaxLength()" then return self~int(self~got(k,"length",-1))
    when key=="get_Table()" then do
      if t==.nil then return self~null
      return t
    end
    otherwise self~no(o)
  end
  return .nil

/* ---- DataRowCollection, DataRow ---- */
::method rows
  use arg o,c,member,key,args
  t=self~got(c,"of"); list=self~got(t,"rows")
  select
    when key=="get_Count()" then return self~int(list~items)
    when key=="GetEnumerator()" then return self~enumerate(o,"DataRow",list)
    when key=="get_Item(int32)" then return self~rowAt(list,args[2]~v)
    when key=="Add(class System.Data.DataRow)" then do
      r=args[2]
      if r~v=0 then self~no(o,"Adding a null row is not modelled.")
      if self~got(r,"table")~v\=t~v then self~bad("This row already belongs to another table.")
      if self~got(r,"state")\=1 then self~bad("This row already belongs to this table.")
      self~enter(t,r,4)
      return .nil
    end
    when key=="Add(object[])" then do
      self~plainColumns(o,t)
      columns=self~got(t,"columns")
      if args[2]~v=0 then self~no(o,"Adding a null array is not modelled.")
      n=self~heap~object(args[2]~v)~length
      if n>columns~items then self~bad("Input array is longer than the number of columns in this table.")
      r=self~new("DataRow")
      self~put(r,"table",t); self~put(r,"state",1)
      do k=1 to n                              /* here a null is an empty field, also for a number */
        v=self~heap~element(args[2]~v,k-1)
        if v~v\=0 then self~give(o,r,columns[k],v)
      end
      self~enter(t,r,4)
      return r
    end
    when key=="RemoveAt(int32)" then self~leaves(t,self~rowAt(list,args[2]~v))
    when key=="Remove(class System.Data.DataRow)" then do
      if args[2]~v=0 then self~no(o)
      if self~place(list,args[2])=0 then self~no(o,"Removing a row that is not in the table is not modelled.")
      self~leaves(t,args[2])
    end
    when key=="Clear()" then self~emptyRows(t)
    otherwise self~no(o)
  end
  return .nil
::method rowAt private
  use arg list,n
  if n<0 | n>=list~items then self~outside("There is no row at position" n".")
  return list[n+1]
::method enter                             /* a row goes into its table */
  use arg t,r,state
  do k over self~got(t,"columns")
    if \self~got(k,"nullable") then if self~cell(r,k)==.nil then self~raise("Data.NoNullAllowedException","Column '"self~got(k,"name")"' does not allow nulls.")
  end
  self~put(r,"state",state)
  self~put(t,"rows",self~got(t,"rows")~copy~~append(r))
::method leaves private
  use arg t,r
  list=self~got(t,"rows")~copy
  list~delete(self~place(list,r))
  self~put(t,"rows",list); self~put(r,"state",1)
::method cell                              /* the reference in a field, or .nil: DBNull */
  use arg r,k
  v=self~got(r,"C"k~v)
  if v==.nil then return .nil
  if v~v=0 then return .nil
  return v
::method setCell                           /* v: a reference, or .nil for DBNull */
  use arg r,k,v
  if v==.nil then v=self~null
  self~put(r,"C"k~v,v)
::method out private                       /* a field as the program gets it: a number is in a new box each time */
  use arg r,k
  v=self~cell(r,k)
  if v==.nil then return self~dbNull
  type=self~heap~object(v~v)~type
  if type~left(4)=="box " then return .CilValue~new("O",self~heap~newBox(type~substr(5),self~heap~boxed(v~v)))
  return v
::method row
  expose env
  use arg o,r,member,key,args
  t=self~got(r,"table"); columns=self~got(t,"columns")
  select
    when member=="get_Item" | member=="set_Item" | member=="IsNull" then do
      select case o~paramTypes[1]
        when "int32" then k=self~columnAt(columns,args[2]~v)
        when "string" then do
          name=env~textOf(args[2]); n=self~find(o,columns,name)
          if n=0 then self~bad("Column '"name"' does not belong to table" self~got(t,"name")".")
          k=columns[n]
        end
        when "class System.Data.DataColumn" then do
          k=args[2]
          if k~v=0 then self~no(o,"A null column is not modelled.")
          if self~place(columns,k)=0 then self~no(o,"A column of another table is not modelled.")
        end
        otherwise self~no(o)
      end
      if o~paramTypes~items\=1+(member=="set_Item") then self~no(o)
      if member=="IsNull" then return self~int(self~cell(r,k)==.nil)
      if member=="get_Item" then return self~out(r,k)
      state=self~got(r,"state")
      if self~got(k,"identity",.false) then self~no(o,"A new value for a column that counts by itself is not modelled.")
      if \self~got(k,"nullable") then if args[3]~v=0 then self~no(o,"A null for a column that takes none is not modelled.")
      if \self~got(k,"nullable") then if self~heap~object(args[3]~v)~type=="class System.DBNull" then self~no(o,"A null for a column that takes none is not modelled.")
      self~give(o,r,k,args[3])
      if state=2 then self~put(r,"state",16)
    end
    when key=="get_ItemArray()" then do
      a=self~heap~newArray("object",columns~items)
      do n=1 to columns~items; self~heap~setElement(a,n-1,self~out(r,columns[n])); end
      return .CilValue~new("O",a)
    end
    when key=="get_RowState()" then return self~int(self~got(r,"state"))
    when key=="get_Table()" then return t
    when key=="Delete()" then do
      if self~got(r,"state")\=4 then self~no(o,"Delete is modelled for a row that was added and not yet accepted.")
      self~leaves(t,r)
    end
    otherwise self~no(o)
  end
  return .nil

/* A value of the program goes into a field: it must be of the column's type, or be made so. */
::method give private
  expose env
  use arg o,r,k,v
  type=self~got(k,"type"); name=self~got(k,"name"); heap=self~heap
  if v~kind\=="O" then self~no(o)
  if v~v=0 then do
    if type\=="string" & type\=="object" then self~bad("Cannot set Column '"name"' to be null. Please use DBNull instead.")
    if type=="object" then self~no(o,"A null in a column of objects is not modelled.")
    self~setCell(r,k,.nil)
    return
  end
  ob=heap~object(v~v); from=ob~type
  if from=="class System.DBNull" then do; self~setCell(r,k,.nil); return; end
  if type=="object" | from==type | from=="box" type then do; self~setCell(r,k,v); return; end
  whole="int8 -128 127 int16 -32768 32767 int32 -2147483648 2147483647 int64 -9223372036854775808 9223372036854775807 uint8 0 255 uint16 0 65535 uint32 0 4294967295 uint64 0 18446744073709551615"
  p=wordpos(type,whole); n=.nil
  if from~left(4)=="box " then if wordpos(from~substr(5),"int8 int16 int32 int64 uint8 uint16 uint32 uint64")>0 then n=env~shown(o,from~substr(5),heap~boxed(v~v))
  new=.nil
  select
    when type=="string" & n\==.nil then new=self~str(n)
    when p>0 & (n\==.nil | from=="string") then do
      shown=n
      if from=="string" then do
        shown=ob~text; t=shown~translate("     ","090A0B0C0D"x)~strip
        sign=""; digits_=t
        if t~left(1)=="-" | t~left(1)=="+" then do; sign=t~left(1); digits_=t~substr(2); end
        if digits_=="" | verify(digits_,"0123456789")>0 then self~unfit(o,"The input string '"shown"' was not in a correct format.",shown,name,type)
        n=digits_~strip("L","0"); if n=="" then n=0
        if sign=="-" & n\=0 then n="-"n
      end
      if n<word(whole,p+1) | n>word(whole,p+2) then do
        if from=="string" then self~no(o,"A number as a text that is too large for its column is not modelled.")
        short=cilRuntimeName("box" type)~substr(8); article="a"; if pos(short~left(1),"IU")>0 then article="an"
        self~unfit(o,"Value was either too large or too small for" article short".",shown,name,type)
      end
      kind="I4"; if type=="int64" | type=="uint64" then kind="I8"
      if type~left(1)=="u" then self~no(o,"A column of" type "takes only values of its own type here.")
      new=.CilValue~new("O",heap~newBox(type,.CilValue~new(kind,n)))
    end
    when type=="valuetype System.Decimal" & n\==.nil then new=self~decimal(.array~of(n<0,n~abs,0))
    when type=="valuetype System.Decimal" & (from=="box float64" | from=="box float32") then do
      size=8; if from=="box float32" then size=4
      d=.CilDecimal~fromFloat(heap~boxed(v~v)~v,size,env~cpu~program~runtime)
      if \d~isA(.Array) then self~no(o,"A number too large for a decimal is not modelled.")
      new=self~decimal(d)
    end
    when type=="float64" & n\==.nil then do
      if n~abs>9007199254740992 then self~no(o)
      new=.CilValue~new("O",heap~newBox(type,.CilValue~new("R8",cilFloatParse(n,8))))
    end
    otherwise nop
  end
  if new==.nil then self~no(o,"A value of the type" from~changeStr("box ","") "for a column of the type" type "is not modelled.")
  self~setCell(r,k,new)
::method decimal private
  expose env
  use arg parts
  return .CilValue~new("O",self~heap~newBox("valuetype System.Decimal",.CilDecimals~new(env)~value(parts)))
::method unfit private
  use arg o,why,shown,name,type
  self~bad(why"Couldn't store <"shown"> in" name "Column.  Expected type is" cilRuntimeName("box" type)~substr(8)".")

/* ---- DataSet, DataTableCollection ---- */
::method set
  expose env
  use arg o,s,member,key,args
  select
    when key=="get_Tables()" then return self~part(s,"DataTableCollection")
    when key=="get_DataSetName()" then return self~str(self~got(s,"name"))
    when key=="set_DataSetName(string)" then self~put(s,"name",env~textOf(args[2]))
    otherwise self~no(o)
  end
  return .nil
::method tables
  expose env
  use arg o,c,member,key,args
  s=self~got(c,"of"); list=self~got(s,"tables")
  select
    when key=="get_Count()" then return self~int(list~items)
    when key=="GetEnumerator()" then return self~enumerate(o,"DataTable",list)
    when key=="get_Item(int32)" then do
      if args[2]~v<0 | args[2]~v>=list~items then self~outside("Cannot find table" args[2]~v".")
      return list[args[2]~v+1]
    end
    when key=="get_Item(string)" | key=="Contains(string)" then do
      n=self~find(o,list,env~textOf(args[2]))
      if member=="Contains" then return self~int(n>0)
      if n=0 then return self~null
      return list[n]
    end
    when key=="Add(class System.Data.DataTable)" then do
      t=args[2]
      if t~v=0 then self~no(o)
      if self~got(t,"set")\==.nil | self~got(t,"name")=="" | self~find(o,list,self~got(t,"name"),.true)>0 then self~no(o,"Adding a table that has no name, or a name that is there, or that is in a DataSet is not modelled.")
      self~intoSet(s,t)
      return .nil
    end
    otherwise self~no(o)
  end
::method intoSet
  use arg s,t
  self~put(t,"set",s)
  self~put(s,"tables",self~got(s,"tables")~copy~~append(t))

/* ---- for CilSqlClient ---- */
/* The names a result's columns get in a table: one without a name is Column1 and so on, one that is there gets a number. */
::method namesOf
  use arg given
  out=.array~new
  do name over given
    if name=="" then do; root="Column"; try="Column1"; n=1; end
    else do; root=name; try=name; n=0; end
    do while self~among(out,try); n=n+1; try=root||n; end
    out~append(try)
  end
  return out
::method among private
  use arg list,name
  do x over list; if x~caselessEquals(name) then return .true; end
  return .false
/* The columns of a result in a table, those that are missing added.  types: as fields and boxes name them.
   -> array of columns */
::method columnsFor
  use arg o,t,names,types
  out=.array~new
  do n=1 to names~items
    p=self~find(o,self~got(t,"columns"),names[n],.true)
    if p=0 then k=self~addColumn(o,t,names[n],types[n])
    else k=self~got(t,"columns")[p]
    out~append(k)
  end
  return out
::method addRow                            /* values: references, or .nil for DBNull; state 2: unchanged */
  use arg o,t,columns,values,state=2
  r=self~new("DataRow")
  self~put(r,"table",t); self~put(r,"state",1)
  do n=1 to columns~items
    if values[n]\==.nil then self~give(o,r,columns[n],values[n])
  end
  self~enter(t,r,state)
