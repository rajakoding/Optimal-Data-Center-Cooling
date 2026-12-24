# Generative AI Usage Log

Record each significant use of generative AI: what it did, how it was checked,
and which team member reviewed it. "Pending" means no team member has reviewed
it yet. Keep the chat logs as well.

| Date | Tool | What the AI did | How it was checked | Human review |
|---|---|---|---|---|
| 2026-12-24 | Claude Code | Collected and summarized project and competition requirements (`docs/requirements.md`) | Read from the official MathWorks pages and the hub wiki | Pending |
| 2026-12-24 | Claude Code | Drafted the project plan (`docs/plan.md`) | Compared with the competition dates and rubric | Pending |
| 2026-12-24 | Claude Code with MATLAB MCP Server | Wrote and ran `tests/smokeTestSimscapeFluids.m` | Ran in MATLAB R2026b: steady-state energy balance error 0.024 % | Pending |
| 2026-12-24 | Claude Code with web search | Drafted `docs/literature.md`: sources and parameter values | Numbers tagged [S] were read from the cited pages or PDFs; [A] are assumptions | Pending |
| 2026-12-24 | Claude Code with MATLAB MCP Server | Drafted `docs/scenarios.md`, wrote and ran `MATLAB/generateSampleProfiles.m` | Ran in MATLAB R2026b: five files of 1441 rows, value ranges checked, no Code Analyzer issues | Pending |
| 2026-12-24 | Claude Code with MATLAB MCP Server | Wrote the plant parameters, model build script, simulation and metrics functions, tests and `docs/model.md` | Ran in MATLAB R2026b: 5 of 5 tests pass, five scenarios run, no Code Analyzer issues. Not validated against measured data | Pending |
| 2026-12-24 | Claude Code with MATLAB MCP Server | Built the thermostatic baseline, its tuning search, tests and `docs/baseline.md` | Ran in MATLAB R2026b: 52 tuning candidates, 7 of 7 tests pass, no scenario outside limits | Pending |
| 2026-12-24 | Claude Code with MATLAB MCP Server | Added the chiller minimum load, built and tuned the PI controller, fitted the prediction model, built the MPC, wrote `docs/controllers.md` | Ran in MATLAB R2026b: model checked one hour ahead on unused data; three MPC design faults found in simulation and fixed | Pending |
| 2026-12-24 | Claude Code with MATLAB MCP Server | Ran the comparison, performance envelope and sensitivity analysis; wrote `run_project.m`, `docs/evaluation.md`, `docs/next-steps.md` and the README | 13 of 13 tests pass; quick run executed. Found that the MPC breaks limits under model error | Pending |
| 2026-12-24 | Claude Code with MATLAB MCP Server and web access | Corrected the chiller efficiency against ASHRAE 90.1, added a model error correction to the MPC, added sources to `docs/literature.md`, translated the requirements note, wrote the team guide and video script draft | 14 of 14 tests pass; the correction was checked on one mismatch case. Results not yet recalculated | Pending |
