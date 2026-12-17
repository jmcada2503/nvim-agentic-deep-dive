# Agent flows as pure, persisted state machines

A Deep dive's long-running flows (stages, Validator, Critic, Repair rounds, stuck handling, `needs_input` pauses, Fix runs) are explicit state machines written as pure transition functions, `step(state, event) -> new_state, effects[]`. An imperative runner executes the effects (spawn an agent run, persist, ask the user, start a timer) and feeds results back as events. The machine state is plain data, persisted with the dive, so a crash or nvim exit resumes from disk, and the core is tested by feeding events and asserting effects, with no processes or timers.

## Considered Options

- Coroutine async/await: reads naturally, but a suspended coroutine cannot be persisted, so crash resume would need a second, parallel representation of progress.
- Callback chains (the prototypes' `chain`/`run_items`): no persisted state, hard to test, logic tangled with timing.

## Consequences

- Every side effect is an effect value; core code never spawns, writes or schedules.
- The machine state's shape is part of the on-disk schema and follows its migrations.
