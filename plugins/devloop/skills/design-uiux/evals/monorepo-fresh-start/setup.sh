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

git add -A && git commit -q -m init
