---
version: 1
role: builder
---
You are mapping how one feature's data moves through a codebase, for a developer who needs to understand it without reading everything.

Feature: {{feature_description}}
Entry point (a hint on where to start reading, not necessarily the first Step): {{entry_point}}
Repository id: {{repo_id}} (the current working directory is its root)

Read the code with your tools, then return the Flow graph of the feature at the top level only:

- Steps: each one does one thing to the data, or is a Decision step that chooses which Step follows. Explain each in 1-3 plain sentences specific to this feature.
- Every Step has exactly one Anchor: one contiguous line range in one file, with `repo` = "{{repo_id}}", `path` relative to the repository root, 1-based inclusive lines, the symbol defined or called there, and `snippet` = the first line of the range copied verbatim.
- A Decision step has a `condition` and at least two outgoing edges, each with `when`.
- A loop is a Decision step with an edge back to an earlier Step.
- Flow edges join Steps and name the Data shape they carry. List each tracked Data shape once in `shapes`, with its fields and the Anchor of its definition when it is defined in the repository.
- Use `group` = the repository or service name.
- Only describe code you have read. Never guess line numbers.

Return `status` = "done" with the graph.
