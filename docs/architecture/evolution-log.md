# Evolution log requirements

The historian’s purpose is to generate an event log that carries sufficient information for the agent evolution task to extract depersonalized facts (culture) and fitness samples (genome). This note records what the agent log and simulation log must contain so that a caste’s culture and species can be perpetuated outside any single game instance. There is no family.

Companion to agent `docs/architecture/evolution.md` and `docs/architecture/context.md`.

## What the clocks need

- **Culture clock** (agenthost evolution thread): depersonalized facts and standing-bias suggestions written at debrief. Needs the notable events, outcomes, locations, and entity kinds that justify a fact (“the grove is sacred”, “ridge path blocked after rain”).
- **Genome clock** (same thread): fitness samples (task success, survival, efficiency, appropriate compliance, compute) plus the causal tags, enabling/interference events, and lineage that credit assignment requires. Needs enough of the event stream to compute those samples offline.
- **Mind clock**: does not need the historian. Weights live inside the running Lisp script and die with the body.

## Agent log

In addition to the existing columns (`sim_tick`, `generation`, `event_kind`, `agent_id`, `action`, `command`, `target`, `target_kind`, `comment`, `outcome`, `world_version`, `agent_version`), the evolution task benefits from:

- caste / genome id (or actor_base) when known,
- a short causal tag or enabling-event reference when the ruleset can supply one,
- whether the action was under order-pressure, culture-bias, or free choice,
- success/failure relative to the active intention or order,
- a flag-notable bit (player or ruleset) that marks the event as eligible for the next culture or genome pass.

These can be nullable columns or a structured comment. The logger thread still never reads the live view; the calling thread copies the values.

## Simulation log

`simulation_log` is the table this scan reads. `simulation_trace`
is the debug extract and is not this history. The shared row
reserves `caste_id`, `entity_kind`, `x`, and `y`. Those four are
null until an emitter copies them. `battle` and `vitals_change`
are the combat placeholders.

The simulation log should record, at minimum:

- entity birth and death (entity_id, actor_id if assigned, caste_id / genome id, location, sim_tick, world_version),
- notable world changes (terrain, inventory visible to others, hall creation or destruction),
- order issuance and resolution (order id, compulsion level, target caste, outcome),
- first-contact or tech-unlock events that make a new belief key legal (the first-contact key is `simulation_log.target_kind`, the designation seen),
- any fitness-relevant counters the ruleset already tracks (resources delivered, damage dealt/received, time-in-role).

A delivered resource is `resource_kind` and `amount` on the rank-3 flow row. The meat's existence row is not that score. The column roles are `historian/docs/architecture/schema.md`.

These rows let the offline evolution thread reconstruct the history it needs without querying the live simulation.

## User-owned genome and culture store

The hall of heroes (depersonalized facts, confidence, valid-until, source) and the species definitions (input alphabet, desire heads, allowed mutations, sketch templates, innovation tags) are small tagged strings. They can live in a database schema separate from any game instance, owned by a user. Players can then export the agents they have evolved and use them in later games or against other players.

Minds are not stored; they start fresh on every spawn. The historian’s event logs are the raw material from which the agenthost evolution thread writes into this user-owned store. A simple PHP interface can later browse and select genomes and cultures.

No live `actor_id`s or roster entries belong in any of these tables. The game loop never reads them.

## Done when

- Agent log and simulation log contain the fields above (or an equivalent structured payload).
- An offline process can reconstruct a culture-fact and a fitness sample from the logs of a completed session.
- The user-owned schema can store a caste genome and a hall of facts without reference to a live game instance.
