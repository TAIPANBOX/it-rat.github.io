<!-- https://it-rat.com/services/trailryx.html -->

# Trailryx, the record

> A record of what your AI agents did that nobody can quietly change or shorten, where every answer says whether it is proved complete.

Trailryx answers with a completeness proof when it can, and says partial with the reason named when it cannot. And its store is built to erase one person on request without breaking the trail; the shipped node does not expose that yet.

**Where this sits today.** Trailryx seals the shared agent-event bus, and still takes plain OTLP from a collector or straight over the wire.

## The auditor asks. One answer carries a proof, the other admits it cannot.

A question on one of the five provable dimensions is a contiguous range, so its answer carries a proof. A question off them still gets the right rows, marked partial.

## SQL does not become a hole in the proof model.

Every answer says how much of it is proved. SQL is a facade in the tree, not yet a port in the shipped node, which reads through `read`.

## Erase one person in the library, and the trail still verifies.

Trailryx separates the two planes so neither has to give way.

## The number that makes the other number mean something.

A sweep that reports zero only means something if the same harness fails on a disk that lies.

## The offline verifier.

## The newest thing on the bus is a crew of agents.

[CostCrew](https://it-rat.com/services/costcrew.html) writes twenty-three event types. This plane seals the two about money and refuses the other twenty-one by name.

## Limits, in short.

The console has no panel for the record plane yet, so what is sealed is read on the command line. [In the guide](https://it-rat.com/trailryx-guide.html#limits)

Erasure is a library: the shipped node has no erase command and keeps no payload plane, so one subject cannot yet be erased through it. [In the guide](https://it-rat.com/trailryx-guide.html#limits)

Every launcher signs sealed roots through Keyryx and attaches the witness, which runs on the same machine, so a date an outside party vouches for needs an anchor off it. [In the guide](https://it-rat.com/trailryx-guide.html#limits)

### The Trailryx guide

## What an auditor can check for themselves

**Q: How is this different from an append-only log with hashes on it?**
A hash chain tells you whether a record was edited. It cannot tell you whether the rows you were handed are all the rows there are, and that is the question an auditor actually asks. Trailryx answers with a completeness proof on the five ways a record is indexed: by its own id, by time, by agent, by run and by type of event. A question on anything else still gets the right rows, and the answer is marked partial with the reason named, so a partial answer can never be read as a complete one.

**Q: Can one person be erased without breaking the trail?**
Yes, by design. The plane the proofs are built on holds identifiers, numbers, hashes and timestamps, and any prose sits in a payload encrypted under that subject's own key. Erasing the subject drops the key; the record keeps the payload's hash, size and key id, so the chain around it still verifies and the place where something was removed stays visible. Today that erasure is a library: the shipped node has no erase command and keeps no payload plane, so one subject is not erased through it yet.

**Q: What does somebody who does not trust us need to check a sealed pack?**
One binary, `trailryx-verify`, which runs offline and carries no third-party code, so it can be read rather than trusted. It is a download on the repository's releases page with a checksum file signed keyless by Sigstore, and there is no Windows build. Its verdict proves the chain was not altered and which key signed it. The launchers sign each sealed root through Keyryx and attach the witness, and that witness runs on the same machine, so a date an outside party vouches for needs an anchor off the box.

**Q: Do I need the rest of the stack to use it?**
No. It takes plain OTLP, from a collector or straight over the wire, so it is useful to anyone who has traces. Inside the stack it seals the shared agent-event bus on a schedule. There is no console panel for the record plane, so what is sealed is read on the command line.
