/* Demo: JSON order in -> flat EBCDIC record -> reply JSON.
   Architecture: Tom Dyer. Code: Muse. */
schema=.JsonParser~parse(.stream~new("examples/order-schema.json")~arrayin~makestring)
order=.stream~new("examples/order.json")~arrayin~makestring
say "JSON in:      " order
flat=.FlatRecord~jsonToFlat(order,schema,"CP037")
say "Flat length:  " flat~length "bytes (schema" .FlatRecord~recordLength(schema)")"
say "Flat as ASCII:" .Ebcdic~fromEbcdic(flat,"CP037")
say "Flat hex:     " flat~c2x~left(72)"..."
say "Reply JSON:   " .FlatRecord~flatToJson(flat,schema,"CP037")
say
say "Copybook:"
say .CopybookGenerator~generate(schema)
say "Code page trap: JSON text converted CP037, read back CP1047:"
text='{"a":[1,2]}'
say "  sent:   " text
say "  mangled:" .Ebcdic~fromEbcdicLenient(.Ebcdic~toEbcdic(text,"CP037"),"CP1047")
say "  differences:" .Ebcdic~differences~makestring("L","; ")
::requires "src/JsonBoundary.cls"
