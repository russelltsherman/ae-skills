# devloop

A collection of agent skills for software engineering from concept to delivery and beyond.

## Installation

```
/plugin marketplace add russelltsherman/ae-skills
/plugin install devloop@ae-skills
```

## Skills

- [`project-setup`](skills/project-setup/): reference library of our house conventions for setting up projects, one module per stack (Nx monorepo, TypeScript / Python / Go API, React frontend, Postgres in Docker Compose).

Skills live under [`skills/`](skills/). Create each one with the `skill-creator` skill and its eval loop (see the [repo README](../../README.md#development)).
