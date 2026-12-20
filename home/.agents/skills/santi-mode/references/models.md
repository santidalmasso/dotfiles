# Model configuration

One line per role. The pack's skills name a role; this file names the model it runs on in each harness. Edit a value to change it. `inherit` means omit the model override, so the role runs on the session's model.

Claude Code takes `model` plus `effort` (`low` to `xhigh`). No role runs at `max`: it costs too many tokens for what it adds. pi takes `model` as `provider/id` or a substring; its subagents have no per-call thinking level, so they run at the session's level. OpenCode takes `model` as `provider/id#variant` in `agent()` and `llm()`, and both families are available in one session. Every slug below was checked against `pi --list-models openai` and the Claude Code `Agent` tool on 2026-11-24. The OpenCode ids were checked with `llm()` calls on 2026-12-20. Rerun that check before writing a new one. If the `Agent` tool or pi rejects a model, never pass it again: use the nearest valid model of the same family, or omit `model`, and say so. The OpenAI tiers follow OpenAI's own guide: 6.2 Astra for the most demanding reasoning and coding, 6.2 Sol for complex coding at near-Astra quality and a fifth of the cost, Luna as the fastest and cheapest for focused high-volume work.

# budget: large (xhigh for judgment, high for everything else)

| Role | Claude Code | pi | OpenCode |
|---|---|---|---|
| Bulk reading: how explorers, why investigators, retro tooling, verification source wave, blast-radius scouts | `sonnet`, effort high | `gpt-6-luna` | inherit |
| Workers: feature, bug-fix, refactoring delegates, Comment Sicko | `opus`, effort high | `gpt-6.2-sol` | inherit |
| Verifier | `sonnet`, effort high | `gpt-6-luna` | inherit |
| Judgment and prose: how explainer, why synthesizer, retro judgment and synthesizer | inherit, effort xhigh | `gpt-6.2-astra` | inherit |
| Other family: retro divergent, decision-log trail review | the **second-opinion** skill, `gpt-6.2-sol` | the **second-opinion** skill, `opus` | the **second-opinion** skill: `openai/gpt-6.2-sol#high` from a Claude session, `claude-agent/opus#high` from an OpenAI session |
| Arena runners: one seat per family | `opus`, effort xhigh, plus pi `gpt-6.2-astra` xhigh, headless | `gpt-6.2-astra`, plus `claude --model opus --effort xhigh`, headless | `claude-agent/opus#xhigh` and `openai/gpt-6.2-astra#xhigh` |
| Interrogate adversaries: one seat per family | `opus`, effort high, plus pi `gpt-6.2-sol` high, headless | `gpt-6.2-sol`, plus `claude --model opus --effort high`, headless | `claude-agent/opus#high` and `openai/gpt-6.2-sol#high` |
| Arena cross-judge: other family, read-only | pi `gpt-6.2-astra` xhigh, headless | `claude --model opus --effort xhigh`, headless | `openai/gpt-6.2-astra#xhigh` from a Claude session, `claude-agent/opus#xhigh` from an OpenAI session |

The budget line sets the effort token for every role at once. `large` is the table above, `medium` drops judgment to high, `small` drops everything to medium.
