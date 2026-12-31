# Generative AI Usage

How generative AI was used in this project, what it got wrong, and what a team
member still has to check.

## Tools

| Tool | Used for |
|---|---|
| Claude Code (Claude Sonnet 5.6; Claude Haiku 5.5 for helper subtasks) | planning, code, models, documents, analysis |
| MATLAB MCP Server | running MATLAB and Simulink, reading results and errors |
| MATLAB Agentic Toolkit | guidance for the plain text Live Script |
| Web search and browser | competition rules, sources for parameter values |

## How we worked

A team member stated the goal and made the decisions, in Indonesian. Claude Code
planned the steps, wrote the files, ran them in MATLAB, read the results and
reported back. Claude Code wrote most of the models, code, tests and documents.

## What the team asked for

Requests translated and shortened. The full prompts are in the chat logs, which
the team keeps outside this repository.

| Date | Request |
|---|---|
| 2026-12-24 | Identify what the competition and project #196 require |
| 2026-12-24 | Make a step by step plan |
| 2026-12-24 | Work in a fork of the team repository and move to the main repository when final |
| 2026-12-24 | Build the plant model, then the PI controller and the MPC |
| 2026-12-24 | Finish the evaluation and all documents, so that the team can study them |
| 2026-12-24 | Improve the repository: README, final numbers, demo and figures, more novelty |
| 2026-12-25 | Check the repository against the requirements and run everything |
| 2026-12-25 | Complete this record of AI use |

## Where the AI got it wrong

Testing and checking sources showed these. So far they were found by the AI's
own checks, not by a team member.

| Problem | How it was found | Fix |
|---|---|---|
| The chiller was less efficient than the legal minimum | comparing with ASHRAE 90.1 | efficiency corrected, results recalculated |
| The MPC broke the temperature limit when its model was slightly wrong | sensitivity analysis | correction from measurements |
| MPC commands stuck or oscillated, and a load spike was mispredicted | simulation | four design fixes, listed in [controllers.md](controllers.md) |
| The PI could not use the whole fan when the chiller was full, and the first repair overcooled the water | test with a degraded component | fan reserve plus a supply temperature override |
| The capacity of the MPC was reported as lower than that of the PI | the result did not make sense | a short overshoot at the start was being counted; the first hour is now left out |

## Team review

"Pending" in the log means that no team member has checked the work yet. Do these
checks, then replace "Pending" with your name and the date. Do not sign for
something you have not checked.

- [ ] **Rules:** compare [requirements.md](requirements.md) with the official pages
- [ ] **Sources:** open at least three values tagged [S] in [literature.md](literature.md) and confirm them
- [ ] **Plant:** open `Simulink/dataCenterPlant.slx` and explain each block; run `runtests('tests/testPlantModel.m')`
- [ ] **Controllers:** explain the thermostat, the PI and the MPC in your own words; run `MATLAB/coolingDemo.m`
- [ ] **Results:** run `run_project` and compare the numbers with the README
- [ ] **Fault detection:** read [fault-detection.md](fault-detection.md), including its limits; run `faultStudy`

## Log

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
| 2026-12-24 | Claude Code with MATLAB MCP Server | Recalculated all results; added a fan reserve and a supply override to the PI; built the fault detector, its study and tests; wrote the demo live script and temperature figure; redesigned the README and updated the documents | All tests and the quick run in MATLAB R2026b; results read from `docs/results`. The fault detector was tested on simulation with random noise only | Pending |
| 2026-12-25 | Claude Code with MATLAB MCP Server | Recalculated the performance envelope after finding that one capacity figure was wrong, and filled in the results | Located the violation (1 minute, during the start of the run); checked which limit breaks just above each capacity | Pending |
| 2026-12-25 | Claude Code with web access | Checked the repository against the official competition and project pages; started a run of everything from a clean copy; completed this record | Pages read on 25 December. The run had not finished when this was written | Pending |
| 2026-12-25 | Claude Code with MATLAB MCP Server | Rewrote the README in detail and added `MATLAB/plotOverview.m` with two summary figures | Figures viewed; numbers compared with `docs/results`; links, anchors and diagrams checked | Pending |
| 2026-12-25 | Claude Code with MATLAB MCP Server | Redrew the three README diagrams with right-angle lines and changed the build scripts so that all Simulink models are laid out with straight wires; exported the model images again; added a reading guide under each diagram | Images viewed; 16 of 17 tests passed on the first run (the MPC block rejected parameters sent by a signal tag), all 7 controller tests passed after the fix; quick-run energy unchanged (300.0, 206.5, 179.8 kWh) | Pending |
| 2026-12-25 | Claude Code | Looked at the READMEs of three 2023 student challenge winners, then added background, approach, a diagram of how the parts connect, cause and effect, what is new and a glossary to the README; listed every file in the repository map and centred the title | Descriptions compared with the scripts; links and anchors checked; new diagram viewed | Pending |
| 2026-12-30 | Claude | Updated `docs/next-steps.md`: corrected the results folder path and added three open tasks | Compared with the README limitations, `docs/fault-detection.md` and `MATLAB/coolingDemo.m`; nothing was run in MATLAB | Pending |
| 2026-12-30 | Claude | Added `MATLAB/tankStudy.m`, let the MPC prediction model take a different buffer volume and reported the result in the README | Run by a team member on 30 and 31 December: 2 and 10 m³ on all five days, 17 of 17 tests pass. The 5 m³ case failed to initialise and is not solved | Pending |
