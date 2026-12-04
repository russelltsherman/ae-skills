# AI / agent tooling (out of scope)

**Status: out of scope.** Covers adding model calls or an agent framework to a project's own code (e.g. Gemini, Google ADK, MCP). Agents that help build the project are `agent-orchestration`, not this module. This module holds no guidance yet; nothing here is house style.

## Material for when this module is written

Unreviewed notes from the project-setup gist (`PROJECT.md`, sections "Tech Stack: AI / Agent", "Repository Structure", "Environment & Secrets"):

- **Google Gemini** for vision, generation and structured output.
- **Google ADK** as the agent framework with tool calling.
- **MCP** as the tool-declaration protocol.
- AI agents live in `backend/agents/` in the gist's Python layout.
- `GEMINI_API_KEY` in `.env.example`, with a comment that the key comes from Google AI Studio.
- Not researched: none of this was checked against current upstream docs.
