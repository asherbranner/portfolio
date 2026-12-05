# Clean-Clone Build Verification — portfolio

Date: 2026-12-05 (UTC)
Repo: https://github.com/asherbranner/portfolio.git (branch main, fresh clone)
Branch for this doc: wt/pf11-clean-clone-build

## Commands run (in a fresh scratch clone, no local-only state)

```
git clone https://github.com/asherbranner/portfolio.git work
cd work
npm install
npm run lint
npm test
timeout 5 node server.js   # smoke: server boots and prints "HTTP Server running on port 3000."
```

Note: the repo declares no `build` script in package.json. The declared
verification surface is `lint` + `test`; a boot smoke check was added to
confirm the app starts from a clean checkout.

## Results

| Step | Command | Outcome |
|------|---------|---------|
| Install | `npm install` | OK — 157 packages added, exit 0 (13 npm audit vulns reported; informational only) |
| Lint | `npm run lint` | OK — eslint clean, exit 0 |
| Test | `npm test` | OK — 12 tests, 12 pass, 0 fail, exit 0 |
| Boot smoke | `timeout 5 node server.js` | OK — "HTTP Server running on port 3000.", exit 0 |

## Verdict

PASS — the repo builds/verifies cleanly from a fresh clone with no local-only
state. Install, lint, tests, and boot all succeed on a clean checkout.

Caveats (non-blocking):
- `npm install` reports 13 vulnerabilities (3 low, 2 moderate, 6 high) via
  `npm audit`; not evaluated here, out of scope for this verification.
- No dedicated production build script exists; `server.js` runs directly.
