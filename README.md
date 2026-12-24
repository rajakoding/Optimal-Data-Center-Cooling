# ❄️ Optimal Data Center Cooling

**Solution to MATLAB & Simulink Challenge Project #196 — [Optimal Data Center Cooling](https://github.com/mathworks/MATLAB-Simulink-Challenge-Project-Hub/tree/main/projects/Optimal%20Data%20Center%20Cooling)**

<div align="center">

![Competition](https://img.shields.io/badge/Competition-MathWorks%20Global%20Student%20Challenge%202026-blue)
![Category](https://img.shields.io/badge/Category-Sustainability%20%26%20Renewable%20Energy-green)
![MATLAB](https://img.shields.io/badge/MATLAB-R2026b-orange?logo=mathworks)
![Simulink](https://img.shields.io/badge/Simulink%20%2B%20Simscape%20Fluids-blue?logo=mathworks)

</div>

## 📌 The problem

Cooling is a large and avoidable part of the electricity a data centre uses. It
must keep servers within safe temperatures while both the computing load and the
weather change. This project asks how much energy and carbon a better controller
can save, for a small liquid cooled system in a hot, humid climate (Jakarta).

## 🧩 What is in here

- A **dynamic plant model** in Simulink with Simscape Fluids: 200 servers, a
  water loop with a centrifugal pump, a dry cooler, a trim chiller and a buffer
  tank. Server power depends on utilization **and** temperature.
- A **thermostatic baseline**, a **PI controller** and a **nonlinear model
  predictive controller** (MPC) with load and weather preview.
- Five load and weather scenarios, a performance envelope, a carbon footprint
  comparison and a sensitivity analysis.

![Plant model](Images/plant_model.png)

## 📊 Results

> ⚠️ **Results are being recalculated. Do not quote the numbers below.** They were
> produced before two changes: the chiller efficiency was corrected (0.30 to 0.52
> of the Carnot COP) and the MPC gained a correction for model error.

Totals over five simulated days. Simulation only, synthetic load and weather.

| Controller | Cooling energy | Total CO₂ | Minutes outside limits |
|---|---|---|---|
| Thermostat (baseline) | 2642 kWh | 12 070 kg | 0 |
| PI, no forecast | 2129 kWh (−19 %) | 11 731 kg (−2.8 %) | 0 |
| MPC with forecast | 1760 kWh (−33 %) | 11 485 kg (−4.8 %) | 0 |

![Cooling energy](docs/results/comparison_energy.png)

Three findings that matter as much as the savings:

- **The forecast itself adds almost nothing** on this plant. The MPC saves the
  same with no forecast, an imperfect one or a perfect one.
- **The MPC is not robust to model error.** If the servers run 10 % hotter than
  its model assumes, it breaks the temperature limit; PI does not.
- **Total carbon falls far less than cooling energy**, because the servers
  themselves use most of the electricity.

Details: [docs/evaluation.md](docs/evaluation.md).

## 🚀 How to run

Developed with **MATLAB R2026b**. Required:

- MATLAB, Simulink
- Simscape, **Simscape Fluids**
- Model Predictive Control Toolbox (needs Control System Toolbox)
- Optimization Toolbox

Clone the repository, open its root folder in MATLAB, then:

```matlab
addpath MATLAB
run_project            % quick run, 3 to 6 minutes
```

The quick run prints a table with the baseline and PI on all five scenarios and
the MPC on the nominal day. Expected: `timeOutside_min` is 0 in every row, and
for the nominal day the cooling energy is about 398 kWh (baseline), 306 kWh (PI)
and 241 kWh (MPC).

```matlab
run_project("full")    % every result in docs/results, a few hours
runtests('tests')      % 14 tests, about 4 minutes, all should pass
```

## 🔧 MATLAB and Simulink use

| Part | Tools |
|---|---|
| Plant | Simulink, Simscape thermal liquid, Simscape Fluids pump, MATLAB Function blocks |
| Baseline and PI | Relay and Discrete PID Controller blocks |
| Prediction model | Gray-box fit with `lsqnonlin` |
| MPC | `nlmpc` and the Nonlinear MPC Controller block |
| Automation and tests | Models built by script, `Simulink.SimulationInput`, `matlab.unittest` |

## 📂 Repository structure

```text
MATLAB/        run_project.m and all functions, including the model build scripts
Simulink/      dataCenterPlant, baselineControl, piControl, mpcControl
data/sample/   the five scenarios (CSV)
docs/          documentation; docs/results holds metrics and figures
tests/         unit tests
Images/        model diagrams
```

| Document | Content |
|---|---|
| [model.md](docs/model.md) | plant model and its checks |
| [baseline.md](docs/baseline.md) | thermostatic controller and tuning |
| [controllers.md](docs/controllers.md) | PI, prediction model and MPC |
| [evaluation.md](docs/evaluation.md) | comparison, envelope, carbon, sensitivity |
| [scenarios.md](docs/scenarios.md) | scenarios, limits, metrics |
| [literature.md](docs/literature.md) | sources and assumptions |
| [next-steps.md](docs/next-steps.md) | open work and ideas |
| [requirements.md](docs/requirements.md) | competition rules, brief requirements and status |
| [video-script.md](docs/video-script.md) | draft narration for the video |

## ⚠️ Limits

Nothing here has been validated against a real data centre. Several equipment
sizes are assumptions, the load and weather are synthetic, and the MPC was
designed and checked on the same scenarios it is evaluated on.

## 🤖 Generative AI usage

Claude Code with the MATLAB MCP Server wrote most of the models, code, tests and
documentation, ran the simulations and analysed the results, under the direction
of the team. Each use is recorded in [docs/genai-log.md](docs/genai-log.md),
including whether a team member has reviewed it. Team review is still in
progress.

## 👥 Team

- JHONS JANNER SAMUEL .S
- Ezra
- Muhamad Al Fatih

## 📄 License

[MIT](LICENSE)

## 🏆 Links

[Competition](https://www.mathworks.com/academia/students/competitions/student-challenge/global-student-challenge.html) ·
[Challenge Project Hub](https://github.com/mathworks/MATLAB-Simulink-Challenge-Project-Hub) ·
[Discussion #196](https://github.com/mathworks/MATLAB-Simulink-Challenge-Project-Hub/discussions/27)
