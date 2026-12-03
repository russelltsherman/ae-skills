#!/usr/bin/env bash
set -euo pipefail
git init -q -b main
git config core.excludesFile /dev/null
mkdir -p frontend/src backend/src
cat > package.json <<'J'
{ "name": "crux", "private": true, "workspaces": ["frontend", "backend"] }
J
cat > frontend/package.json <<'J'
{ "name": "@crux/frontend", "private": true, "type": "module",
  "scripts": { "dev": "vite", "build": "vite build" },
  "dependencies": { "react": "^18.3.1", "react-dom": "^18.3.1" },
  "devDependencies": { "vite": "^5.4.0", "@vitejs/plugin-react": "^4.3.1" } }
J
cat > frontend/vite.config.js <<'J'
import { defineConfig } from "vite";
import react from "@vitejs/plugin-react";
export default defineConfig({ plugins: [react()] });
J
cat > frontend/src/main.jsx <<'J'
import React from "react";
import { createRoot } from "react-dom/client";
createRoot(document.getElementById("root")).render(<h1>Crux</h1>);
J
cat > backend/package.json <<'J'
{ "name": "@crux/backend", "private": true, "type": "module",
  "scripts": { "start": "node src/index.js" },
  "dependencies": { "express": "^4.19.2" } }
J
cat > backend/src/index.js <<'J'
import express from "express";
const app = express();
app.get("/health", (_req, res) => res.json({ ok: true }));
app.listen(3000);
J
echo "# crux" > README.md
cat > frontend/requirements.md <<'MD'
# Crux — Requirements

## Problem framing
- **Problem statement:** Members of Crux, an independent climbing gym, need a way to book sessions and classes from their phone because today they phone the front desk and often arrive to find a class full.
- **Primary user:** a regular member (2–3 visits a week), booking on a phone on the way to the gym or the evening before.

## Scope
- Must have: browse upcoming sessions and classes, see spots left, book a session, cancel a booking, staff set class capacity.
- Won't have (this version): in-app payments (members pay at the desk), gear rental, social feed.
MD
cat > frontend/ux-brief.md <<'MD'
# Crux — UX brief

Chosen concept: **Calendar-first**. Members land on a day strip with today's sessions; one tap books.

Primary journey: open app → today's sessions → pick a session → Book session → confirmation with cancel option.
Screens: Session booking (hero), Booking confirmation, My bookings, Staff capacity.
MD
cat > frontend/design-brief.md <<'MD'
# Crux — Design brief

- **Product:** Crux, a booking app for an independent climbing gym.
- **Hero screen:** Session booking.
- **Primary action:** "Book session".
- **Content priority on the hero screen:** 1) the day strip (today plus the next 6 days), 2) sessions for the chosen day with start time, type (open climbing, bouldering class, lead class) and spots left, 3) the Book session button on each session, 4) a full-session state ("Full · join waitlist" is out of scope; show "Full").
- **Principles:** fast on a phone, one-handed, honest about capacity, friendly but not cute.
- **Brand:** independent, chalky, warm; never corporate-gym glossy.
- **Breakpoints:** 360 px phone first, 768 px tablet at the front desk.
- **Won't have:** in-app payments (members pay at the desk), gear rental, social feed.
MD
git add -A && git commit -q -m init
