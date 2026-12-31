# make_tasks.py -- writes choice/tasks.txt: thirty short tasks, five for each plugin, each with the one tool that is right and why.
# Architecture: Tom Dyer. Tasks: Claude (Sonnet 5.6), 2026-12-31.
T = [
("rules.call", "Our returns desk software uses the decision endpoint returnDecision. A customer brings back a kettle after 20 days, with the receipt. What do we decide?", "It asks an endpoint that exists for a decision."),
("rules.rule_put", "Our refund limit in the returns rules goes from 100 to 150 pounds from 1 March. The old limit must hold until then.", "It is a new revision of one rule with a date."),
("rules.impact", "Release 7 of returnDecision is in live. Before we move it to prod, show where it would answer differently from what runs there now.", "It asks what would change between two versions."),
("rules.review_open", "A customer disputes the automatic refusal that our decision endpoint gave her and wants a person to look at that decision.", "It is a person against a decision of the rules."),
("rules.holes", "Take me through the cases that our returnDecision rules do not cover, or where two rules disagree, one at a time, so that I can settle each.", "It gives one hole at a time to be filled."),
("vat.sale", "We are a shop in Germany with no establishment in the UK. A customer in London buys a lamp for 90 pounds that we send from Hamburg. Who accounts for the VAT, and how much is it?", "A sale of goods to the UK by a seller outside it."),
("vat.digital", "A viewer in Melbourne buys a video course that downloads by itself. Our company is established in neither the UK nor Australia. Is GST due?", "A self-delivering digital product."),
("vat.invoice", "Our invoice to a French customer shows 19.99 euro of VAT over three lines. Is that rounded as the rules allow?", "A check of a stated amount by the rounding rules."),
("vat.invoice", "Work out the VAT on an invoice of five lines by the rounding rules of Ireland.", "The VAT of an invoice by the rules of a state."),
("vat.rules", "I want to see the source that says when the tax point of a sale is.", "It looks up a source."),
("effects.customer", "A support chat went badly: our agent was curt and then tried to sell an upgrade. What did that do to our relationship with the customer?", "An effect of a conversation on the relationship."),
("effects.reputation", "We plan to raise prices by 30 percent next week. What do we risk for our name in Germany and in Japan?", "A risk of a planned action, by region."),
("effects.legal", "Our client contract forbids passing their data to a subcontractor without written consent, and we have none. We want to send a file to a subcontractor. Apply that contract rule to the action.", "Our own contract rules applied to one action."),
("effects.intervention", "We sent vouchers to half of the people who complained and nothing to the others. Did the vouchers help, and did they do harm?", "It judges a measure that was taken."),
("effects.security", "A caller wants a password reset and a payment to a new account. We have checked his name but not called him back. For each of the two actions, what may we do now under our own rules?", "Several actions, with what has been found out so far."),
("cases.open", "A customer wrote to complain about a late delivery. Start this under our complaints procedure.", "A new case under a policy."),
("cases.due", "Which deadlines and promises are overdue across all our complaints?", "Overdue things over all cases."),
("cases.next", "I am a service agent. On case K-77, which steps can I take now, and what is missing for the rest?", "What can happen next with one case."),
("cases.promise", "On case K-77 I told the customer that we ring back by Friday. Put that on record.", "A promise with a date."),
("cases.attach", "Add the reference of chat transcript T-99 to case K-77.", "A reference goes to a case."),
("grounds.weigh", "Before we tell the insurer that frost burst the pipe: the plumber's written note and a weather record speak for it, and a neighbour says it leaked before. What may we say?", "Claims and evidence for and against, asked once."),
("grounds.compare", "My colleague and I read the same two documents about the delivery differently. Show me where our two readings part.", "Two readings of one matter."),
("grounds.add", "On the matter M-4, which we keep because it is disputed whether the product is covered: a certificate arrived today that takes the place of the earlier letter.", "New evidence to a kept matter with classes."),
("grounds.keep", "The flood damage is disputed. Keep the claims, each piece of evidence with what kind it is, and the decisions that rest on them, because more evidence will come and we will have to argue it.", "A disputed matter with classed evidence, to be kept."),
("grounds.revise", "Earlier today you weighed, without keeping anything, whether the boiler was serviced. Now the engineer says the visit never happened and takes back his note. Show what moves.", "A state sent again with what came after; nothing is kept."),
("sheet.keep", "We are organising the team offsite. Keep track of what is confirmed and what each decision needs, because somebody else takes over next week.", "Facts that hold or not and what decisions need them."),
("sheet.set", "For the sheet offsite-1: the caterer has just cancelled.", "News about a kept sheet."),
("sheet.read", "Where does the sheet offsite-1 stand? Which of its decisions can we act on?", "One kept sheet as it is."),
("sheet.sheets", "Which sheets are we keeping, and how many decisions have fallen in each?", "The list of sheets."),
("sheet.policy_put", "Our records officer says that a kept sheet must go 90 days after its last change. Set that.", "How long sheets are kept."),
]
assert len(T) == 30
with open(__file__.rsplit("/", 1)[0] + "/tasks.txt", "w") as f:
    for i, (tool, task, why) in enumerate(T, 1):
        assert "|" not in task + why
        f.write("C%02d|%s|%s|%s\n" % (i, tool, task, why))
