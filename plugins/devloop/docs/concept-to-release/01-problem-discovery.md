# 1. Problem Discovery

> **Question this stage answers:** Is this worth solving, and for whom?

[← Overview](../concept-to-release.md) · Next: [2. Requirements →](02-requirements.md)

## Purpose

A vague concept usually arrives as a solution ("we need a dashboard", "let's build an internal developer portal"). Discovery turns it back into a **problem**: who is hurting, how much, and why it matters now. That gives every later stage something to check against. Without it, requirements become a wish list and success can't be measured.

The stage ends with a decision: go ahead, change direction, or stop. Stopping here is cheap. Stopping after the build is not.

## Inputs

- The original idea, request or complaint, and who raised it.
- Any existing data: support tickets, incident history, usage analytics, survey results, sales or churn notes.
- Organizational context: strategy, current priorities, budget cycle.

## Key activities

### Frame the problem

- Rewrite the idea as a problem statement: *"[Who] struggles to [do what] because [cause], which costs [impact]."*
- Separate the **problem** (the pain) from the **proposed solution** (the idea you were handed). Keep the solution as one hypothesis among several.
- Ask "why" repeatedly until you reach an outcome someone actually cares about, such as time, money, risk or revenue.

### Understand the users

- Identify the distinct user groups and stakeholders: the people who use it, pay for it, approve it, operate it, and are affected by it.
- Interview real users about their **past behavior**, not hypothetical futures. "Tell me about the last time you…" beats "Would you use…?". This is the core idea of *The Mom Test*.
- Observe the **current workaround**. People always have one: a spreadsheet, a script, a manual process, or putting up with it. The workaround tells you what the job really is and sets the bar to beat.
- Frame needs as **jobs-to-be-done**: the progress a user is trying to make in a given situation.

### Size the opportunity

- Estimate frequency and severity: how often it happens, to how many people, and what it costs each time.
- Look at alternatives: existing products, open-source tools, internal tools, or doing nothing.
- For internal or platform work, the market is your engineering org. Size it in engineer-hours, incidents avoided, lead time, or cost.

### Define success

- Choose **outcome metrics** (what changes for users or the business), not output metrics (what we ship).
- Set a baseline now. You can't show improvement later without one.
- Name leading indicators you can see soon after launch, and lagging ones that take longer to show.

### Identify the riskiest assumptions

Classify the unknowns, then decide which ones need evidence before committing:

| Risk | Question |
|------|----------|
| Value | Will anyone use it or pay for it? |
| Usability | Can they figure out how to use it? |
| Feasibility | Can we build it with our time, skills and technology? |
| Viability | Does it work for the business: legal, cost, support, strategy? |

(This four-risk framing comes from Marty Cagan's *Inspired*.)

Cheap ways to test assumptions include a fake door, a concierge or manual version, a clickable prototype, a landing page, or a short technical spike.

## Outputs

- **Problem statement**, ideally one paragraph.
- **Target users and personas**, grounded in interviews rather than invented.
- **Success metrics** with baselines.
- **Key assumptions and risks**, with the evidence gathered so far.
- **Go / pivot / stop decision**, written down along with its reasoning.

A one- or two-page brief, sometimes called an opportunity assessment or problem brief, is usually enough.

## Who is involved

Product manager (often leads), designer or user researcher, a senior engineer or architect (feasibility), and the stakeholders who own the budget or outcome. For internal platform work, the platform engineer often plays all these roles. Talking to your internal users matters just as much.

## Exit criteria

- You can say who the user is, what their problem is, and how you'll know it's solved, without describing the solution.
- The biggest value risk has some evidence behind it, not just opinion.
- Someone with authority has agreed to spend time on stage 2.

## Common failure modes

- **Solution-first thinking.** The request names a tool and nobody asks what problem it solves.
- **Talking only to stakeholders, not users.** Managers describe the problem they think their team has.
- **Hypothetical questions.** "Would you use X?" draws polite yeses that predict nothing.
- **No baseline.** Success can't be shown later.
- **Discovery as a phase that ends.** Learning about users should continue through every later stage.

## Feeds into / loops back from

- Feeds **[2. Requirements](02-requirements.md)** with the problem, users, metrics and constraints.
- Gets revisited when design or build uncovers that the problem was misunderstood, and in **[8. Operate & Learn](08-operate-and-learn.md)** when the metrics come in.

## Further reading

- Marty Cagan, *Inspired* (2nd ed.): product discovery and the four risks.
- Teresa Torres, *Continuous Discovery Habits*: opportunity solution trees, weekly user contact.
- Rob Fitzpatrick, *The Mom Test*: how to interview without getting false positives.
- Clayton Christensen et al., *Competing Against Luck*: jobs-to-be-done.
- UK Design Council, "Double Diamond" model: the first diamond is discover/define.
