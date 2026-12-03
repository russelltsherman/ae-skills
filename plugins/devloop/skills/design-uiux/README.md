# UX/UI workflow: a Claude skill

One skill that takes a product idea from requirements to finished UI in three phases: requirements, then UX, then UI.

The rule behind it: **the AI does the manual work, not the critical thinking.** It finds the questions, generates the options and writes everything up. You make every decision.

Made by Jad at [AI Tooltip](https://aitooltip.com). **[Read the full guide →](https://aitooltip.com/uxui-skill)**

## The three phases

Each phase goes wide, then narrows down.

| Phase | What happens | Output |
|---|---|---|
| **1. Requirements:** the right problem | Claude interviews you in short rounds, with options and a recommended answer for each question. It runs a blind-spot round, a coverage check and an assumptions sign-off, then narrows everything into a problem statement you confirm. | `requirements.md` |
| **2. UX discovery:** the right solution | 3 genuinely different solution concepts, compared against your requirements. You pick one, and it's mapped into a journey, user flows, a screen inventory and a hero screen. No visuals yet. | `ux-brief.md`, `design-brief.md` |
| **3. UI:** the rule of three | On a Claude Design canvas: 3 directions for the hero screen, you pick one, then 3 variations of it, you pick the winner. Then a critique, a design system, and the rest of the screens. Each round is a row of 3 on the canvas, with your picks marked. | the canvas, a design system, `ui-progress.md` |

Claude stops at every decision point and waits for you, and it asks before moving on to the next phase.

## Use it

Start a new conversation and either run `/devloop:design-uiux` (Claude Code) or describe what you want to build:

> I want to build an app for an independent climbing gym where members book sessions and classes.

### Stop and pick up later

The files are the save points. Each phase saves its output in the design directory: the repo root, or in a monorepo the subproject that holds the interface (for example `frontend/`), which you confirm at the start, so you can stop after any phase and continue in a new conversation. The skill checks which files exist and picks up from there:

- no files → phase 1
- `requirements.md` → phase 2
- `design-brief.md` → phase 3
- `ui-progress.md` → back to the same canvas, at the round where you stopped

You can also jump to a phase directly, for example `/devloop:design-uiux ui` if you already have a design brief.

## What's in the skill

```
design-uiux/
├── SKILL.md                  ground rules, where to start, the stops between phases
├── LICENSE
└── phases/
    ├── 1-requirements.md
    ├── 2-ux-discovery.md
    └── 3-ui.md
```

Claude reads only the file for the phase it's in, so the UI instructions don't leak into the requirements interview.

## Notes

- **Phase 3 uses Claude Design canvases inside Claude.** If your account can't create them, the skill builds each option as an HTML file you can compare side by side.
- **A default design system changes round 1.** If you have one set as default, the canvas uses it, so the 3 directions share its colors and type and differ in layout, hierarchy and signature instead. Ask the skill to design without it if you want the full range.

## About

Made by **Jad** at **AI Tooltip**.

- Guide for this skill: [aitooltip.com/uxui-skill](https://aitooltip.com/uxui-skill)
- YouTube: [@AI.Tooltip](https://www.youtube.com/@AI.Tooltip)
- Website: [aitooltip.com](https://aitooltip.com)

## License

[MIT](LICENSE). Use it, change it and share it. Keep the copyright notice when you do.
