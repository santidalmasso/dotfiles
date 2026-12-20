---
name: arena
description: "Spawn N parallel candidates at the same task, pick a base, graft the strongest parts of the losers into it. Use for /arena, 'arena this', 'throw it in the arena', or when one attempt at a non-trivial artifact would lock in the wrong shape."
disable-model-invocation: true
---

# Arena

Read `../santi-mode/references/models.md` for the arena rows. Outside OpenCode, also read `../santi-mode/references/harness.md` for this harness's tools.

Open a todolist with one entry per phase (Frame, Fan out, Cross-judge, Pick, Graft, Verify) before launching anything.

## Phase A: Frame

Every candidate gets the same prompt, so the prompt is the contract.

1. State the artifact each candidate is producing.
2. Derive the rubric, 3-6 concrete gradeable criteria for what success looks like on *this* task. It is the picker's tool in Phase D. Candidates only see the task.
3. Pick the runners from the `Arena runners` row in `models.md`. The default is one seat per family. If the harness rejects a model, use the nearest valid model of the same family or drop the seat, keep at least two runners, and say so. Spawn more runners when the arena covers multiple design directions. Use the same model N times when the work is generation-bound rather than judgment-sensitive. Pick each seat's effort for the job, per the Subagents section of the **santi-mode** skill.
4. Give each candidate its own output location, per the **separate-before-serializing-shared-state** principle skill. For code, that means a git worktree: `git worktree add <scratch>/arena-<slug>/candidate-<n> -b arena/<slug>-<n>`, or `isolation: "worktree"` for a Claude Code subagent. For anything else, use `<scratch>/arena-<slug>/candidate-<n>/`.

Write the task to `<scratch>/arena-<slug>/task.md`. Include the artifact, the shared grounding (file paths to read), and the instruction to write the artifact plus a short `RATIONALE.md` in the candidate's own location. The rationale names the alternatives the candidate considered and what it rejected. Leave the rubric out of it.

## Phase B: Fan out

Launch every seat at once. Each seat gets a pointer to `task.md` and its own output path.

**In OpenCode, with `agent()`.** When the `execute` tool's guide lists `agent()`, run every seat from one script. `task` and `root` are absolute paths:

```js
const seats = [
  { n: 1, model: "<Claude runner>" },
  { n: 2, model: "<OpenAI runner>" },
]
const runs = await Promise.allSettled(
  seats.map((seat) =>
    agent(`Read ${task} and follow it. Work only inside ${root}/candidate-${seat.n}.`, {
      agent: "general",
      model: seat.model,
      label: `arena candidate ${seat.n}`,
    }),
  ),
)
return runs.map((run, i) => ({
  candidate: seats[i].n,
  report: run.status === "fulfilled" ? run.value : `failed: ${run.reason}`,
}))
```

`Promise.allSettled` keeps one failed seat from dropping the others.

**Everywhere else.** The seat in your own family is a subagent from the "Worker that edits" row of `harness.md`, run in the background. Tell it to report its worktree path in its reply, since the harness picks that path. The other family's seat runs headless per step 3 of the **second-opinion** skill, from its own worktree, with write access in place of the read-only flags: pi with `--tools read,grep,find,ls,bash,edit,write`, Claude with `--permission-mode auto`. If the other family's CLI cannot run, run that seat in your own family and say so.

If a candidate produces no output, proceed with N-1 and note the dropout.

## Phase C: Cross-judge

After all Phase B candidates complete, take the model from the `Arena cross-judge` row in `models.md`. The judge is never from the parent's family. If that model is rejected or its seat cannot run, use the nearest valid model of the same family, or skip the judge, and say so. Write its brief to `<scratch>/arena-<slug>/judge.md`. Give it the rubric and the candidates by path label (candidate-1, candidate-2), but not which model wrote which. Have it score each criterion per candidate and recommend a base with rationale. Run it read-only through step 3 of the **second-opinion** skill. When the judge should run the candidates' tests, give it a shell: `agent: "general"` in OpenCode, `bash` added to pi's `--tools`, or `--permission-mode auto` for Claude. Its brief still says "do not edit files". Don't spawn it while candidates are still writing.

## Phase D: Pick a base

Read every candidate end to end before picking. Score each against the rubric criterion by criterion, not on holistic feel, and compare with the cross-judge when Phase C ran one. Agreement on the base confirms the pick. Disagreement means one of you is biased or the rubric was ambiguous. Read both rationales before deciding.

Pick the base a future maintainer can extend most easily without breaking invariants. When two feel tied, prefer the cleaner boundary or smaller API, per the **laziness-protocol** principle skill.

## Phase E: Graft

Walk each losing candidate once more for what is worth porting into the base, usually one or two things per candidate, not most of it. Fold each graft in by hand, per the **redesign-from-first-principles** principle skill, so the result stays coherent under one mental model. Don't paste mechanically.

If the candidates converge on one shape, that is strong agreement. Note it and ship the consensus shape. No graft is needed. If they wildly diverge, Phase A was under-specified. Reframe and re-run rather than averaging the divergence.

## Phase F: Verify

Verify the synthesized artifact like any other output, per the **prove-it-works** principle skill. If verification finds a problem the arena missed, either Phase A was wrong (re-frame and re-run) or a candidate caught it and you missed the graft (go back to Phase E). Don't paper over it.

Then clean up what the arena created. Remove its worktrees with `git worktree remove`, and delete its `arena/<slug>-*` branches once the synthesis has landed.

In the arena's report, name the base and why, the cross-judge's verdict or that Phase C skipped the judge, and each graft with its source candidate.
