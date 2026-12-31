/* l_vat.rex -- vat.sale and vat.invoice with 200 lines, the most allowed.
 *  Architecture: Tom Dyer. This program: Claude (Sonnet 5.6), 2026-12-31. */
sl = .MutableBuffer~new; il = .MutableBuffer~new
do i = 1 to 200; sl~append(',{"price":'0.10 + i / 100',"category":"'word("STANDARD CHILD_CLOTHES", 1 + i // 2)'"}'); il~append(',{"price":0.33,"rate":25}'); end
SALE = '{"sellerInBusiness":true,"supply":"GOODS","deliveredTo":"GB","goodsAt":"ELSEWHERE","exciseOrGift":false,"value":80,"marketplace":false,"customerVatNumber":false,"prices":"GROSS","lines":['sl~string~substr(2)'],"supplied":"2027-01-15","registeredFrom":"2026-06-01","periods":"QUARTERLY","ends":2}'
INV = '{"country":"SE","lines":['il~string~substr(2)'],"stated":{"vat":16.50}}'
do q over .array~of(.array~of("sale", SALE), .array~of("invoice", INV))
  c = .Clock~new(q[1]": 200 lines")
  do i = 1 to .Calls~of(20) + 3
    c~start; o = .VatDoor~ask('2026-12-23T21:00:00Z', q[1], q[2]); if o["status"] \= 200 then say o["body"]~left(300); c~stop(o["status"] = 200, o["body"]~length)
    if c~worst > 2 & i >= 8 then leave
  end
  c~say; say "SIZE request" q[2]~length "bytes"
end
::requires "Clock.cls"
::requires "RulesCrypto.cls"
::requires "VatDoor.cls"
