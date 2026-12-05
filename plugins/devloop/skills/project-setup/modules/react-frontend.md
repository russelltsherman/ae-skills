# React frontend

A browser single-page app in React and TypeScript, built with Vite and served by one of our API backends. The app talks to its backend through relative `/api` URLs: in development the Vite dev server proxies them, in production the backend serves both the built files and `/api` from one origin.

**Pairs with:**
- `typescript-api`, `python-api`, `go-api`: the backend serves `/api` and, in production, the files this module builds. Its Dockerfile gets the frontend build stage (see Container image) and its module says where the static files go.
- `nx-monorepo`: the app lives in the Nx workspace and `nx-monorepo` says how it is created and how pnpm, Node and CI are set up at the workspace level. The libraries, auth pattern, configuration and tests here still apply inside the app.

## Create

Standalone (outside Nx), from the repo root:

```bash
pnpm create vite frontend --template react-ts --eslint
cd frontend
pnpm add react-router axios
pnpm add -D tailwindcss @tailwindcss/vite \
  vitest @vitest/coverage-v8 jsdom \
  @testing-library/react @testing-library/dom @testing-library/user-event @testing-library/jest-dom \
  msw prettier
```

- `react-ts` gives TypeScript from the first file. `--eslint` makes the template set up ESLint, our linter (see Linting and formatting).
- With pnpm, template flags follow the directory directly; the `--` separator is npm's form.
- Write `.nvmrc` with the current Node LTS version (see Install-latest traps for how pnpm gets onto the machine).

## Layout

```
frontend/
├── src/
│   ├── pages/            # one component per route
│   ├── components/       # reusable UI pieces
│   ├── context/          # React context providers (AuthContext, theme, …)
│   ├── lib/api.ts        # the one axios instance, with interceptors
│   ├── mocks/            # MSW handlers.ts and server.ts
│   ├── test/setup.ts     # Vitest setup file
│   ├── __tests__/        # Vitest + Testing Library + MSW tests
│   ├── index.css         # @import "tailwindcss"; and the @theme block
│   └── main.tsx
├── .nvmrc
├── eslint.config.js      # as the template writes it (flat config)
├── package.json
├── pnpm-lock.yaml        # committed
├── pnpm-workspace.yaml   # pnpm settings, e.g. allowBuilds
└── vite.config.ts
```

## Libraries and tooling

| Concern | Choice | Why |
|---|---|---|
| Language | TypeScript | The `react-ts` template, typed from the start |
| Build and dev server | Vite | HMR, the `/api` proxy, and the config Vitest reads |
| UI | React | |
| Routing | React Router, the `react-router` package | `react-router-dom` no longer exists on current releases |
| HTTP | axios | One instance with interceptors carries the auth pattern |
| Styling | Tailwind CSS via `@tailwindcss/vite` | Theme lives in CSS; no JS config file |
| Tests | Vitest + jsdom + Testing Library (`react`, `dom`, `user-event`, `jest-dom`) | Vite-native; tests behaviour, not implementation |
| Coverage | `@vitest/coverage-v8` | Vitest's default provider, installed explicitly |
| API mocks | MSW | The same handlers serve tests and, optionally, dev |
| Lint and format | ESLint flat config + typescript-eslint, Prettier | Per SHARED-RULES.md |
| Package manager | pnpm, installed without Corepack | pnpm's own guidance |

Import routing APIs from `react-router`, and DOM-specific ones from `react-router/dom`.

Use React Router's **declarative mode** (`<BrowserRouter>` with `<Routes>`) by default. Switch to **data mode** (`createBrowserRouter` with `<RouterProvider>`) when routes need loaders or actions.

### API client and auth pattern (`src/lib/api.ts`, `src/context/`)

The gist's auth pattern:
- `AuthContext` (in `src/context/`) provides `user`, `login()`, `logout()` and `loading`. `login()` stores the token in `localStorage`; `logout()` removes it.
- `ProtectedRoute` wraps every authenticated page and sends a signed-out user to the login page.
- One axios instance with `baseURL: '/api'`. A request interceptor adds the stored token; a response interceptor catches 401, clears the token and redirects to login.

```ts
import axios from 'axios'

export const api = axios.create({ baseURL: '/api' })

api.interceptors.request.use((config) => {
  const token = localStorage.getItem('token')
  if (token) config.headers.Authorization = `Bearer ${token}`
  return config
})

api.interceptors.response.use(
  (response) => response,
  (error) => {
    if (error.response?.status === 401) {
      localStorage.removeItem('token')
      window.location.assign('/login')
    }
    return Promise.reject(error)
  },
)
```

Every component calls the backend through `api`, never a bare `axios` or `fetch`, so the token and the 401 handling apply everywhere.

## Configuration

### `vite.config.ts`

```ts
/// <reference types="vitest/config" />
import { defineConfig } from 'vite'
import react from '@vitejs/plugin-react'
import tailwindcss from '@tailwindcss/vite'

export default defineConfig({
  plugins: [react(), tailwindcss()],
  server: {
    proxy: {
      // backend URL: the Compose service name inside a container, localhost on the host
      '/api': 'http://<backend-host>:<backend-port>',
    },
  },
  test: {
    environment: 'jsdom',
    setupFiles: ['./src/test/setup.ts'],
    coverage: {
      provider: 'v8',
      include: ['src/**/*.{ts,tsx}'],
      // each metric set to the shared threshold from SHARED-RULES.md
      thresholds: { lines: T, functions: T, branches: T, statements: T },
    },
  },
})
```

- Keep the React plugin the template wrote; add `tailwindcss()` beside it.
- `coverage.include` makes untested files count against the threshold. `T` stands for the shared coverage threshold (SHARED-RULES.md); `coverage.thresholds` is where Vitest enforces it.

### Tailwind CSS

`src/index.css` starts with `@import "tailwindcss";`. Theme customisation goes in an `@theme` block in that CSS. Create no `tailwind.config.js`: the CSS-first setup has no JS config file, and a JS config is no longer detected automatically.

### `package.json` scripts

Keep the template's `dev`, `build`, `lint` and `preview`, and add:

```json
"test": "vitest",
"test:run": "vitest run",
"coverage": "vitest run --coverage",
"format": "prettier --write ."
```

`vitest` watches in a terminal and runs once in CI; `test:run` always runs once. pnpm passes extra arguments straight through (`pnpm test:run src/__tests__/Login.test.tsx`), with no `--`.

## Local development

- `pnpm dev` serves the app with HMR and proxies `/api` to the backend (shared frontend-packaging rule).
- In a container, start the dev server with `pnpm dev --host`: Vite listens on `localhost` only by default, which nothing outside the container can reach. Point the `/api` proxy at the backend's Compose service name, not `localhost`.
- Optional dev-time mocking: add the `msw/vite` plugin and enable mocking through `virtual:msw` behind `import.meta.env.DEV`, reusing `src/mocks/handlers.ts`. The plugin serves the worker script itself, so there is no `public/mockServiceWorker.js` to keep in sync, and nothing ships in production builds. Add `/// <reference types="msw/vite/client" />` for its types. See [`msw/vite`](https://mswjs.io/api/vite).

## Testing

- Tests live in `src/__tests__/`, named `*.test.tsx` / `*.test.ts`. Test what the user sees and does: render, interact through `userEvent.setup()`, assert on the DOM with jest-dom matchers.
- Mock the backend with MSW, never by stubbing `api` or axios. Handlers live in `src/mocks/handlers.ts` and import `http` and `HttpResponse` from `msw/http`; `src/mocks/server.ts` exports `setupServer(...handlers)` from `msw/node`. Override a handler per test with `server.use(...)`.
- `src/test/setup.ts` loads jest-dom, runs the MSW server, and cleans up the DOM. Testing Library's auto-cleanup needs a global `afterEach`, which Vitest doesn't provide by default, so the setup file calls `cleanup` itself:

```ts
import '@testing-library/jest-dom/vitest'
import { cleanup } from '@testing-library/react'
import { afterAll, afterEach, beforeAll } from 'vitest'
import { server } from '../mocks/server'

beforeAll(() => server.listen())
afterEach(() => {
  cleanup()
  server.resetHandlers()
})
afterAll(() => server.close())
```

- `pnpm coverage` fails below the threshold; that is the run CI uses.

## Linting and formatting

- ESLint with the flat config the `--eslint` template writes (`eslint.config.js`), using typescript-eslint. Keep its React rules.
- Prettier owns formatting; ESLint rules cover correctness only. `pnpm format` rewrites, `pnpm exec prettier --check .` checks.

## CI

GitHub Actions, one job for the frontend (standalone; under `nx-monorepo` the workspace CI covers it):

```yaml
- uses: pnpm/action-setup@<latest release>
- uses: actions/setup-node@<latest release>
  with:
    node-version-file: frontend/.nvmrc
    cache: pnpm
    cache-dependency-path: frontend/pnpm-lock.yaml
- run: pnpm install
- run: pnpm lint
- run: pnpm exec prettier --check .
- run: pnpm coverage
- run: pnpm build
```

Run the steps with `working-directory: frontend`. Take each action's latest release when the workflow is written (shared versions rule). `setup-node` reads Node from `.nvmrc`, so Node is declared once. `pnpm/action-setup` reads the pnpm version from `packageManager` / `devEngines.packageManager` in `package.json` when no `version` input is given; record it there. In CI, `pnpm install` uses the frozen lockfile automatically.

## Container image

The frontend has no image of its own (shared frontend-packaging rule). It builds in the first stage of the backend's multi-stage Dockerfile, and the backend's runtime stage copies the output:

```dockerfile
FROM node:<version from .nvmrc>-slim AS frontend-build
# install pnpm here without Corepack, as pnpm's Docker page shows
WORKDIR /app
COPY frontend/package.json frontend/pnpm-lock.yaml frontend/pnpm-workspace.yaml ./
RUN pnpm install --frozen-lockfile
COPY frontend/ .
RUN pnpm run build

# … backend stages …
# COPY --from=frontend-build /app/dist <static dir the backend serves>
```

Copy `pnpm-workspace.yaml` before the install, because it carries `allowBuilds`. The backend module says which directory it serves static files from.

## Install-latest traps (as of December 2026)

- **React Router:** install `react-router` and import from `react-router` and `react-router/dom`. `react-router-dom` was removed in React Router v8; its last release is an older major, so adding it pulls in an outdated router.
- **pnpm build scripts:** pnpm runs no dependency build script unless the package is listed in `allowBuilds` in `pnpm-workspace.yaml`, and the install fails when a dependency has an unapproved one. Approve only the packages the install names.
- **pnpm release age:** `minimumReleaseAge` defaults to one day, so "latest" means the newest release at least a day old. A release from today is not installable yet; take the newest the install accepts.
- **Corepack:** install pnpm directly, never through Corepack; pnpm's docs say not to use it.
- **Tailwind CSS config:** configure through CSS (`@import "tailwindcss";`, `@theme`) and the Vite plugin. The CSS-first setup arrived in Tailwind CSS v4; older guides' `tailwind.config.js` and `@tailwind` directives no longer apply.
- **MSW imports and options:** import handlers and `HttpResponse` from `msw/http`, and use `onUnhandledFrame` where older code used `onUnhandledRequest`. Both arrived in MSW v3. Calling `server.listen()` on a server that is already listening throws.
- **ESLint config:** flat config only; ESLint no longer reads `.eslintrc*` files.

## Sources

- Baseline: the project-setup gist, `PROJECT.md`, "Frontend Conventions (JS/TS)" (structure, auth pattern, testing): https://gist.github.com/russelltsherman/5eb40a4b74e3c71939e717ea165c2c89
- Scaffold: [Vite guide](https://vite.dev/guide/#scaffolding-your-first-vite-project); [react.dev: build a React app from scratch](https://react.dev/learn/build-a-react-app-from-scratch); `--eslint` flag: [create-vite changelog](https://github.com/vitejs/vite/blob/main/packages/create-vite/CHANGELOG.md)
- Dev server host and proxy: [Vite server options](https://vite.dev/config/server-options)
- React Router: [upgrading from v7](https://reactrouter.com/upgrading/v7)
- Tailwind CSS: [Using Vite](https://tailwindcss.com/docs/installation/using-vite); [upgrade guide](https://tailwindcss.com/docs/upgrade-guide)
- Vitest: [guide](https://vitest.dev/guide/); [CLI](https://vitest.dev/guide/cli); [coverage](https://vitest.dev/guide/coverage); [coverage config](https://vitest.dev/config/coverage#coverage-thresholds)
- Testing Library: [RTL intro](https://testing-library.com/docs/react-testing-library/intro/); [RTL setup](https://testing-library.com/docs/react-testing-library/setup/); [user-event](https://testing-library.com/docs/user-event/intro); [jest-dom with Vitest](https://github.com/testing-library/jest-dom#with-vitest)
- MSW: [2.x to 3.x migration](https://mswjs.io/docs/migrations/2.x-to-3.x); [Node.js integration](https://mswjs.io/guides/integrations/node); [Vite integration](https://mswjs.io/guides/integrations/vite); [`msw/vite`](https://mswjs.io/api/vite)
- ESLint: [v10 migration](https://eslint.org/docs/latest/use/migrate-to-10.0.0); [configuration files](https://eslint.org/docs/latest/use/configure/configuration-files)
- pnpm: [installation](https://pnpm.io/installation); [continuous integration](https://pnpm.io/continuous-integration); [Docker](https://pnpm.io/docker); [supply-chain security](https://pnpm.io/supply-chain-security); [settings](https://pnpm.io/settings); [`pnpm run`](https://pnpm.io/cli/run); [pnpm/action-setup](https://github.com/pnpm/action-setup#readme)
- Node version file in CI: [actions/setup-node advanced usage](https://github.com/actions/setup-node/blob/main/docs/advanced-usage.md)
- Research notes: `.devloop/research/gist-stacks-upstream-gaps.md`, section 2 (React frontend), C8 and D3
