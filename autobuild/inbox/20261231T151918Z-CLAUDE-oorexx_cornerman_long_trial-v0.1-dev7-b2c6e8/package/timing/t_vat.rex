/* t_vat.rex -- the time of one call of a plugin, at the plugin and without the core. Needs the plugin and RulesCrypto on REXX_PATH.
 *  Architecture: Tom Dyer. Code: Claude (Fable 5.2), 2026-12-31. */
SALE = '{"sellerInBusiness":true,"supply":"GOODS","deliveredTo":"GB","goodsAt":"ELSEWHERE","exciseOrGift":false,"value":80,"marketplace":false,"customerVatNumber":false,"prices":"GROSS","lines":[{"price":45,"category":"STANDARD"},{"price":35,"category":"CHILD_CLOTHES"}],"supplied":"2027-01-15","registeredFrom":"2026-06-01","periods":"QUARTERLY","ends":2}'
CARD = '{"sellerInBusiness":true,"buyerIn":"GB","viewerIn":"AU","buyerIsBusiness":false,"buyerVatNumber":false,"marketplace":false}'; INV = '{"country":"SE","lines":[{"price":0.33,"rate":25},{"price":0.33,"rate":25},{"price":0.33,"rate":25}],"stated":{"vat":0.24}}'
do q over .array~of(.array~of("sale", SALE), .array~of("digital", CARD), .array~of("invoice", INV)); c = .Clock~new("vat."q[1]); do i = 1 to 103; c~start; o = .VatDoor~ask('2026-12-23T21:00:00Z', q[1], q[2]); c~stop(o["status"] = 200, o["body"]~length); end; c~say; end
::requires "Clock.cls"
::requires "RulesCrypto.cls"
::requires "VatDoor.cls"
