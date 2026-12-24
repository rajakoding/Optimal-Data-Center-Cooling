# 📋 Project Plan — Optimal Data Center Cooling (#196)

Target: submit to the **MathWorks Global Student Challenge 2026** by **23 February 2027** (hard deadline: 5 March 2027).

Use the registration and submission forms on the
[competition page](https://www.mathworks.com/academia/students/competitions/student-challenge/global-student-challenge.html).
The forms on the Challenge Project Hub project page belong to a different program.

## Milestones

| Milestone | Dates | Done when |
|---|---|---|
| M0: Setup and registration | 24–29 Dec 2026 | Team registered, roles agreed, Simscape Fluids smoke test runs |
| M1: Research, scenarios, metrics | 29 Dec – 5 Jan 2027 | Architecture chosen, parameters sourced, scenarios and metrics written |
| M2: Dynamic plant model | 6–19 Jan | Open-loop model runs all scenarios and passes the energy balance check |
| M3: Baseline controller | 20–26 Jan | Tuned thermostat results and metrics for all scenarios |
| M4: Predictive controller | 27 Jan – 9 Feb | Predictive controller beats or matches baseline, trade-offs explained |
| M5: Evaluation | 10–13 Feb | Comparison, performance envelope and carbon footprint results |
| M6: Packaging | 14–18 Feb | `MATLAB/run_project.m` runs end to end on a clean clone |
| M7: Video | 16–22 Feb | 3–5 minute video uploaded with `#GlobalStudentChallenge2026` in the title |
| M8: Submission | 23 Feb | Competition submission form sent |

## Steps

### M0: Setup and registration
- [ ] Confirm every member is an enrolled student and at least 18
- [ ] Choose the team representative and register on the competition page
- [ ] Agree on roles
- [x] Start `docs/genai-log.md` (tool, task, what was verified)
- [x] Build a minimal Simscape Fluids thermal liquid loop to confirm the license works

### M1: Research, scenarios, metrics
- [ ] Answer the research questions in `docs/literature.md`
- [x] Choose the cooling architecture (proposed: liquid loop with server thermal mass, pump, heat exchanger, chiller or dry cooler)
- [ ] Source every parameter, including the temperature limit (ASHRAE TC 9.9) and grid emission factor
- [x] Define scenarios in `docs/scenarios.md`: nominal day, peak load, heat wave, load spike, combined worst case
- [x] Define metrics: maximum temperature, time outside band, cooling energy (kWh), PUE, kg CO₂e, actuator switching
- [x] Put sample load and weather profiles in `data/sample/`

### M2: Dynamic plant model
Build and test one piece at a time.
- [x] Server heat model that depends on utilization and temperature, P(u, T)
- [x] Coolant loop with pump
- [x] Heat exchanger and chiller or dry cooler with ambient temperature input
- [x] Connect load and weather profiles
- [x] Validate: energy balance, step responses, plausible operating points
- [x] Check simulation speed

### M3: Baseline controller
- [x] Thermostat with hysteresis
- [x] Tune it fairly, and record how
- [x] Run all scenarios and save metrics

### M4: Predictive controller
- [x] Obtain a reduced-order model from the plant for the controller
- [x] Design MPC using load and weather forecasts
- [x] Add a continuous controller without forecast (PI) to separate the value of prediction
- [x] Test with imperfect forecasts
- [x] Use the same plant, scenarios and limits as the baseline

### M5: Evaluation
- [x] Temperature regulation comparison
- [x] Performance envelope: highest IT load held within limits, per controller
- [x] Energy and carbon footprint difference
- [x] Sensitivity to key assumptions

### M6: Packaging
- [x] One entry point: `MATLAB/run_project.m`
- [x] Quick test in `tests/` with expected output
- [x] README: problem, approach, MATLAB/Simulink use, GenAI use, structure, results
- [ ] All code and documentation in English, relative paths only
- [ ] Run from a clean clone

### M7: Video
- [ ] Script: problem, Simulink demo, GenAI demo, results
- [ ] Record, caption if not in English, upload to YouTube

### M8: Submission
- [ ] Repository public, video link works
- [ ] Submit the competition form. The entry cannot be changed until judging ends

## Roles (proposal, to be agreed)

| Role | Proposed owner | Scope |
|---|---|---|
| Modeling | Jhons | Plant model, validation |
| Control | Ezra | Baseline and predictive controllers |
| Data, analysis, docs | Muhamad Al Fatih | Profiles, metrics, carbon, README, video |

Every member must be able to explain the whole solution, including AI-assisted parts.

## Ideas for novelty (optional, only if M4 is on time)

- Pre-cool the coolant loop when outside air is cool or grid carbon intensity is low
- Predict component failures under each controller (detection done, prediction open)
- Optimal placement of critical loads
