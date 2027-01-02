/* Plan42KnownApis.cls -- the APIs that an essay may name, each by a code.
 *
 * One line for each: code | state | method | path | what it answers | words that
 * a wish for it uses.  States:
 *   BUILT    the address is written and passed Autobuild as a Cornerman plugin.
 *            Whether it is switched on at cornerman.rasenfalcon.com is not known here.
 *   PLANNED  named in a plan or in the provider gateway; there is no address yet.
 *   AGENT    a tool for an LLM over MCP; an app has no address for it.
 * Taken from the plugins on git main of 1 January 2027: vat dev12, trade dev1, rules
 * dev28, effects dev8, cases dev6, grounds dev12, sheet dev3, and from
 * oorexx_cornerman_provider_gateway dev3 (ChatGPT).
 *
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6), 1 Jan 2027.
 */
::class P42KnownApis public

/* code -> a directory: code state method path what words */
::method table class
  expose known order
  if \var("KNOWN") then do
    known = .directory~new
    order = .array~new
    do line over .resources["KNOWN_APIS"]
      if line~strip == "" | line~left(1) == "#" then iterate
      parse var line code "|" state "|" method "|" path "|" what "|" words
      a = .directory~new
      a["code"] = code~strip
      a["state"] = state~strip
      a["method"] = method~strip
      a["path"] = path~strip
      a["what"] = what~strip
      a["words"] = words~strip~makeArray(",")
      known[a["code"]] = a
      order~append(a)
    end
  end
  return known

::method all class
  expose known order
  self~table
  return order

/* the suppliers of a language model */
::method llms class
  return .array~of("xai", "chatgpt", "claude", "google", "deepseek")

/* other words for them that a model writes */
::method llm class
  use arg word
  w = word~lower~strip
  select
    when wordPos(w, "xai grok x.ai") > 0 then return "xai"
    when wordPos(w, "chatgpt openai gpt") > 0 then return "chatgpt"
    when wordPos(w, "claude anthropic") > 0 then return "claude"
    when wordPos(w, "google gemini") > 0 then return "google"
    when w == "deepseek" then return "deepseek"
    otherwise return ""
  end

/* the built codes that a wish in plain words may mean, at most three */
::method forWish class
  use arg text
  out = .array~new
  low = " "text~lower~translate(" ", ",.;:!?()/-")" "
  do a over self~all
    if a["state"] == "AGENT" then iterate
    do w over a["words"]
      if low~pos(" "w~strip" ") > 0 then do
        if out~items < 3 then out~append(a)
        leave
      end
    end
  end
  return out

::resource KNOWN_APIS
# tax
vat.sale|BUILT|POST|/api/vat/sale|a sale to the UK by a seller abroad: who accounts for the VAT, the rate, the amount, the VAT period|vat on a sale,uk vat,foreign seller
vat.digital|BUILT|POST|/api/vat/digital|is UK VAT or Australian GST due on a digital product|digital product,download tax,gst
vat.invoice|BUILT|POST|/api/vat/invoice|work out or check the VAT of an invoice by the rounding rules of an EU state or the UK|vat,tax on an invoice,sales tax
vat.rules|BUILT|GET|/api/vat/rules|every VAT rule with its source and dates|vat rules
# goods over a border
trade.find|BUILT|POST|/api/trade/find|which commodity codes may fit goods that are said in plain words|commodity code,tariff code,customs code,hs code
trade.below|BUILT|POST|/api/trade/below|the codes under a code, and which of them can be declared|
trade.details|BUILT|POST|/api/trade/details|duty, lower rates, bans and licences for a code and a country|customs,duty,import,export,customs duty
trade.note|BUILT|POST|/api/trade/note|the legal notes of a chapter of the tariff|
trade.words|BUILT|GET|/api/trade/words|every field and an example for the trade codes|
trade.origin|BUILT|POST|/api/trade/origin|the rules of origin and the proofs for a country and a code|rules of origin,certificate of origin
# decisions by your own rules
rules.decide|BUILT|POST|/api/decide/@NAME@|a decision by your own business rules, kept and dated, at an endpoint that you named|business rules,eligibility,decide by our rules,discount rules
rules.process|BUILT|POST|/api/process/@NAME@|run a chain of checks and API calls that you set up|workflow,chain of checks
rules.gateway|BUILT|POST|/api/gateway/@NAME@|pass a call of an app on, redirect, refuse or answer it by your rules|api gateway
# what an action does
effects.customer|BUILT|POST|/api/effects/customer|what a conversation did to the relationship with a customer|tone of a conversation,customer relationship
effects.reputation|BUILT|POST|/api/effects/reputation|what a planned action risks for the reputation, by region|reputation
effects.legal|BUILT|POST|/api/effects/legal|what your own rules and contracts say to an action|contract terms,our contracts
effects.intervention|BUILT|POST|/api/effects/intervention|did a measure help, and did it harm|did it help
effects.security|BUILT|POST|/api/effects/security|what may be done now, with what was found out|suspicious,security incident
effects.words|BUILT|GET|/api/effects/words|every field, allowed word and an example for the effects codes|
# complaints and other cases
cases.next|BUILT|POST|/api/cases/next|what can happen next with a case, and who may do it|
cases.get|BUILT|POST|/api/cases/get|one case, as a role sees it|
cases.find|BUILT|POST|/api/cases/find|the cases of a subject, a state or an owner|
cases.due|BUILT|POST|/api/cases/due|what is overdue and what comes next|
cases.reminders|BUILT|POST|/api/cases/reminders|who must be reminded of what now|
cases.policies|BUILT|POST|/api/cases/policies|the ways of working that are stored|
cases.words|BUILT|GET|/api/cases/words|the words of a way of working, with two examples|
cases.open|BUILT|POST|/api/casework/open|open a case: a complaint, a referral|complaint,complaints,help desk,support ticket
cases.attach|BUILT|POST|/api/casework/attach|attach a reference to a case|
cases.step|BUILT|POST|/api/casework/step|take a step with a case, when the way of working allows it|
cases.promise|BUILT|POST|/api/casework/promise|record a promise, such as a callback|call back,callback
cases.settle|BUILT|POST|/api/casework/settle|keep, move or cancel a promise|
cases.reminded|BUILT|POST|/api/casework/reminded|say that reminders arrived|
cases.policy|BUILT|POST|/api/casework/policy|publish a way of working|
# what a decision rests on
grounds.weigh|BUILT|POST|/api/grounds/weigh|what may be said, and which decisions stand, by claims and their evidence|weigh the evidence,evidence
grounds.revise|BUILT|POST|/api/grounds/revise|what new evidence changes|
grounds.compare|BUILT|POST|/api/grounds/compare|where two readings of a matter part|
grounds.words|BUILT|GET|/api/grounds/words|every field and word, with examples|
sheet.read|BUILT|POST|/api/sheet/read|a kept matter: which facts hold and which decisions stand|
sheet.words|BUILT|GET|/api/sheet/words|every field and its meaning|
sheet.keep|BUILT|POST|/api/sheetwork/keep|keep a matter with its facts, its decisions and what each needs|
# planned: one address of ours before many suppliers, by the provider gateway
speech.transcribe|PLANNED|||speech to text|speech to text,transcribe,voice note
speech.say|PLANNED|||text to speech|read aloud,text to speech
text.translate|PLANNED|||a text in another language|translate,translation,other languages
text.moderate|PLANNED|||is a text fit to be shown|moderation
text.classify|PLANNED|||which of some kinds a text is|
text.entities|PLANNED|||the names, places and dates in a text|
document.read|PLANNED|||the text on a scan or a photo|scan,ocr,photo of a receipt
document.extract|PLANNED|||the fields of a document, such as an invoice|read the invoice,extract
web.search|PLANNED|||a search of the web|web search
web.extract|PLANNED|||the text of a web page|
text.embed|PLANNED|||numbers that say what a text is about|
text.rerank|PLANNED|||texts in the order in which they fit a question|
image.make|PLANNED|||a picture from words|generate a picture,make a picture
image.edit|PLANNED|||a picture changed by words|
image.look|PLANNED|||what is on a picture|what is on the photo
video.make|PLANNED|||a film from words|
video.look|PLANNED|||what happens in a film|
audio.make|PLANNED|||a sound or music from words|
# for an agent, over MCP; an app has no address for these
bench|AGENT|||run C, Objective-C, PL/I or assembly step by step, with faults|
cage|AGENT|||a network of emulated machines to break and wind back|
brand|AGENT|||a brand as a book: voice, claims with evidence, a check of a text|
ringside|AGENT|||a manual that is written by doing it|
task|AGENT|||a programming job as a plan with tests|
browser|AGENT|||open and read pages on named sites|
branches|AGENT|||the ways an agent looked at, and what closed each|
teach|AGENT|||lessons that a person taught on web pages|
::END
