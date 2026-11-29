<!-- https://it-rat.com/services/heraldyx.html -->

# Heraldyx, the alerts plane

> The part of the agent stack that writes to you: it reads the event log, decides what is worth a human tonight, and mails it with links into your console.

Heraldyx reads the shared event log the others already write, decides which of those events a human should hear about tonight rather than tomorrow, and sends one mail. It comes from your own box, and it carries links into your own console.

## A hundred and twenty events arrive. Twenty-one messages leave.

A scripted run of scripts/burst-demo.sh: 120 events into the real binary with the default limits. Watch where the other hundred stop.

## Five steps, in this order, and the order is the point.

The decision layer is a pure function over an event and a few counters. It performs no I/O at all, which is what makes the awkward cases (a burst, a restart, a clock that moved) testable without a mail server. A provider outage is one mail per window and not one per failed call: a dependency_failed repeats on the dependency, not on the run.

## Four short paragraphs, and three links that are views.

What happened with its numbers, what the box already did about it, what happens if nobody acts, and where to look. Nothing in it is text a model wrote.

**Q: 1 
 
 
 A new message from your box 
 prod-box · 02:14 · budget_exhausted 
 
 Plain text, no images, no tracking pixel, and no button that acts. Open it to read the whole thing, headers included. 
 open ↗**

### The links are views, never actions

A link that acts is an unauthenticated capability held by anyone who sees or forwards the message. You sign in at the console, and a destructive action asks for your passkey there.

### Identifiers and numbers, never content

Mail leaves your perimeter through a server nobody here controls, so the renderer allows twenty-two named keys and then checks the shape of every value on top.

### Who is answerable comes from a passport

Not from the event, which carries the agent and who it acted for, and neither of those is the owner. No passport means no owner line rather than a guess.

## Every message it sent, sealed, on a volume the planes cannot reach.

Every message leaves one hash-chained record behind it, in the envelope the rest of the stack speaks, so when it was sent can be proved.

## The boundaries, stated rather than discovered at three in the morning.

A message that cannot be delivered is logged, recorded as a refusal and dropped, and quiet hours hold alerts below critical but never a critical. [In the guide](https://it-rat.com/heraldyx-guide.html#limits)

A fact about a whole organisation, such as a spend spike, has no agent to name, so it is never mailed; it lives in the console and in each plane's own API. [In the guide](https://it-rat.com/heraldyx-guide.html#limits)

A process that creates a plane's file first, or a writer forging its own stream, gets past the source check, and the checkpoint gate that narrows this is off by default. [In the guide](https://it-rat.com/heraldyx-guide.html#limits)

## Twelve planes write the log it reads.

It mails about what other planes wrote, so its reach grows with theirs.

### The Heraldyx guide

## When the box writes to you, and what it will not put in a mail

**Q: Why does the alert mail have no button that acts?**
A link that acts is a capability held by anyone who sees or forwards the message, and mail gateways prefetch links, which would fire the action before a person read the sentence beside it. So every link is a view into your own console. You sign in there, and a destructive action asks for your passkey.

**Q: Will it flood me during an outage?**
No. A severity floor, a ten-minute window that folds repeats together and an hourly ceiling stand between the log and your inbox. A provider that is down repeats on the dependency rather than on each failed call, so a storm is one mail per window. A critical always passes the ceiling, and whatever is held is summarised.

**Q: Can a prompt or a secret end up in my inbox?**
The mail carries identifiers and numbers, never content. The renderer allows twenty-two named keys from an event and checks the shape of every value on top, because a live secret is perfectly identifier-shaped and mail leaves your perimeter through a server nobody here controls. Nothing in a message is text a model wrote.

**Q: What happens when the mail server is down?**
The message is logged, written into the dispatch record as a refusal and dropped. There is no retry queue inside the one process allowed out, and the event itself stays in the log. The record says a server accepted a message, never that it was delivered, and a daily pulse mail means a quiet box cannot pass for a dead one.
