/* A sale whose order line cannot be written leaves the stock as it was.
   Run in the folder of the ooRexx shop:  rexx save_fails.rex EMPTY_FOLDER */
parse arg d
d = d"/"
p = .ProductList~new(d"fp.txt")
c = .CustomerList~new(d"fc.txt")
o = .OrderList~new(c, d"fo.txt")
l = .OrderLineList~new(o, p, d"fl.txt")
n = p~add("lavender", "", 8.5, 1)
p~act(n, "publish")
p~act(n, "restock", 5)
a = o~add(c~add("Bob", "b@x.uk", "1 Road"), "")
k = l~add(a, n, 2, 8.5)
call SysMkDir d"fl.txt.new"
first = try(l, a, n)
held = p~get(n)~stock .ProductList~new(d"fp.txt")~get(n)~stock l~count
call SysRmDir d"fl.txt.new"
say first held try(l, a, n) p~get(n)~stock .OrderLineList~new(o, p, d"fl.txt")~count
exit 0

::routine try
  use arg l, a, n
  signal on syntax
  k = l~add(a, n, 2, 8.5)
  return "kept"
syntax:
  return "refused"

::requires "order_line_list.cls"
::requires "order_list.cls"
::requires "customer_list.cls"
::requires "product_list.cls"
