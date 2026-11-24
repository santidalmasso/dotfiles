# Model configuration

One line per role. The pack's skills name a role; this file names the model it runs on in each harness. Edit a value to change it. `inherit` means omit the model override, so the role runs on the session's model.

Claude Code takes `model` plus `effort` (`low` to `xhigh`). No role runs at `max`: it costs too many tokens for what it adds. pi takes `model` as `provider/id` or a substring; its subagents have no per-call thinking level, so they run at the session's level. Every slug below was checked against `pi --list-models openai` and the Claude Code `Agent` tool on 2026-11-24. Rerun that check before writing a new one. If the `Agent` tool or pi rejects a model, never pass it again: use the nearest valid model of the same family, or omit `model`, and say so. The OpenAI tiers follow OpenAI's own guide: 6.2 Astra for the most demanding reasoning and coding, 6.2 Sol for complex coding at near-Astra quality and a fifth of the cost, Luna as the fastest and cheapest for focused high-volume work. GPT-6 Astra/Sol, 6.1 Sol/Terra, GPT-5.5, 5.6 Sol/Terra/Luna and 5.3 Codex Spark are previous versions; nothing routes to them.

# budget: large (xhigh for judgment, high for everything else)

| Role | Claude Code | pi |
|---|---|---|
| Bulk reading: how explorers, why investigators, retro tooling, verification source wave, blast-radius scouts | `sonnet`, effort high | `gpt-6-luna` |
| Workers: feature, bug-fix, refactoring delegates, Comment Sicko | `opus`, effort high | `gpt-6.2-sol` |
| Verifier | `sonnet`, effort high | `gpt-6-luna` |
| Judgment and prose: how explainer, why synthesizer, retro judgment and synthesizer | inherit, effort xhigh | `gpt-6.2-astra` |
| Other family: retro divergent, decision-log trail review | the **second-opinion** skill, `gpt-6.2-sol` | the **second-opinion** skill, `opus` |
| Arena runners: one seat per family | `opus`, effort xhigh, plus pi `gpt-6.2-astra` xhigh in a herdr pane | `gpt-6.2-astra`, plus `claude --model opus --effort xhigh` in a herdr pane |
| Architect runners: one seat per family | `opus`, effort xhigh, plus pi `gpt-6.2-astra` xhigh in a herdr pane | `gpt-6.2-astra`, plus `claude --model opus --effort xhigh` in a herdr pane |
| Interrogate adversaries: one seat per family | `opus`, effort high, plus pi `gpt-6.2-sol` high in a herdr pane | `gpt-6.2-sol`, plus `claude --model opus --effort high` in a herdr pane |
| Arena cross-judge: other family, read-only | pi `gpt-6.2-astra` xhigh in a herdr pane | `claude --model opus --effort xhigh` in a herdr pane |

The budget line sets the effort token for every role at once. `large` is the table above, `medium` drops judgment to high, `small` drops everything to medium.
