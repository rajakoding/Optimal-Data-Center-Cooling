<div align="center">

# ❄️ Optimal Data Center Cooling

**Cooling a server room in a hot, humid climate with less electricity — without letting the servers overheat.**

Solution to [MATLAB & Simulink Challenge Project #196](https://github.com/mathworks/MATLAB-Simulink-Challenge-Project-Hub/tree/main/projects/Optimal%20Data%20Center%20Cooling)<br>
for the [MathWorks Global Student Challenge 2026](https://www.mathworks.com/academia/students/competitions/student-challenge/global-student-challenge.html).

![Category](https://img.shields.io/badge/Category-Sustainability%20%26%20Renewable%20Energy-2e7d32)
![MATLAB](https://img.shields.io/badge/MATLAB-R2026b-e16737?logo=mathworks)
![Simulink](https://img.shields.io/badge/Simulink%20%2B%20Simscape%20Fluids-0076a8?logo=mathworks)
![Controller](https://img.shields.io/badge/Control-Nonlinear%20MPC-6a1b9a)
![Tests](https://img.shields.io/badge/Tests-17%20passing-brightgreen)
![License](https://img.shields.io/badge/License-MIT-blue)

</div>

![Thermostat, PI and MPC compared on energy, carbon, chiller starts and largest IT load](docs/results/overview.png)

## ✨ At a glance

We built a 144 kW liquid cooled server room in Simulink, ran it through five
days of changing load and weather, and compared an ordinary thermostat with
smarter control.

| What we measured | Thermostat → our MPC | Change |
|---|---|---|
| ⚡ Cooling electricity, 5 days | 1878 → 1221 kWh | **−35 %** |
| 🌱 Total carbon, servers included | 11 550 → 11 119 kg CO₂ | **−3.7 %** |
| 🔁 Chiller starts (compressor wear) | 212 → 32 | **−85 %** |
| 🖥️ Largest IT load on a peak day, same equipment | 160 → 225 kW | **+40 %** |
| 🌡️ Minutes outside temperature limits | 0 → 0 | **none** |
| 🩺 Degraded equipment found before temperatures show it | 40 of 40 faulty runs | **0 false alarms** on 3 healthy days |

> [!IMPORTANT]
> All numbers come from **simulation** with **synthetic** load and weather.
> Nothing has been validated against a real data centre. See
> [limitations](#-limitations).

<!-- Video link goes here once it is recorded. -->

## 🧭 Contents

- [The challenge](#-the-challenge) (background and approach)
- [The system](#-the-system)
- [Test days](#-test-days)
- [Three controllers](#-three-controllers)
- [How MATLAB and Simulink are used](#-how-matlab-and-simulink-are-used)
- [How everything connects](#-how-everything-connects)
- [Results](#-results)
- [Fault detection](#-fault-detection)
- [What is new here](#-what-is-new-here)
- [Getting started](#-getting-started)
- [Repository map](#-repository-map)
- [Generative AI usage](#-generative-ai-usage)
- [Limitations](#-limitations)
- [Glossary](#-glossary)
- [Team and references](#-team)

## 🎯 The challenge

Data centres turn almost all their electricity into heat, and removing that heat
costs more electricity. Cool too hard and energy is wasted; cool too little and
servers throttle or fail. The load and the weather change all day, so a fixed
setting is rarely the right one.

### Why it matters

The industry average PUE was 1.54 in 2025
([Uptime Institute](https://datacenter.uptimeinstitute.com/rs/711-RIA-145/images/2025.Annual.Survey.Report.pdf)):
for every kilowatt hour used by IT equipment, about half a kilowatt hour more
goes to cooling and other overhead. Saving part of it lowers the electricity
bill and the carbon footprint, and in a hot and humid city this is harder than
in a cool one:

- Jakarta air averages 26.8 to 28.0 °C each month, so free cooling with outdoor
  air is often not enough.
- The air is humid, so the cooling water may not be colder than 25 °C, or
  moisture condenses on the equipment.

### Our approach in six steps

1. **Model** the server room and its water loop in Simulink.
2. **Create test days** with changing server load and outdoor temperature.
3. **Build a baseline**, an ordinary thermostat, and tune it fairly.
4. **Improve the control**, first with a PI loop, then with predictive control.
5. **Compare** energy, carbon, temperature limits, compressor starts and the
   largest IT load.
6. **Look deeper**: what happens if the model is wrong, or a component slowly
   degrades?

The project brief asks for a plant and controller built with Simscape Fluids,
MATLAB and Simulink, and two answers: **can better control allow a larger
performance envelope**, and **how much carbon does it save?**

| The brief asks for | Our answer | Where |
|---|---|---|
| Plant and controller with Simscape Fluids | thermal liquid loop with a centrifugal pump | [model.md](docs/model.md) |
| Dynamic loads: server load and weather | five daily profiles at 1 min resolution | [scenarios.md](docs/scenarios.md) |
| Heat that depends on load and temperature | server power with temperature dependent leakage | [The system](#-the-system) |
| A thermostatic baseline | tuned by a recorded search | [baseline.md](docs/baseline.md) |
| Predictive or intelligent control | nonlinear MPC, plus a PI for a fair comparison | [controllers.md](docs/controllers.md) |
| Temperatures kept in range | 0 minutes outside in all five scenarios | [Results](#-results) |
| Larger performance envelope | yes, about 40 % more IT load than the thermostat | [Results](#performance-envelope) |
| Carbon footprint difference | about 29 t CO₂ less per year on the nominal day | [Results](#carbon-footprint) |
| *Advanced:* predict component failures | partly: faults are detected and located, not predicted | [Fault detection](#-fault-detection) |
| *Advanced:* placement of critical loads | not done | [next-steps.md](docs/next-steps.md) |

## 🧩 The system

200 servers on a water loop in Jakarta. A dry cooler rejects the heat to the
outdoor air almost for free; a trim chiller takes over when the air is too warm,
at a much higher electricity cost. Deciding how much of each to use is the
control problem.

![Water loop with pump, servers, dry cooler, trim chiller and buffer tank, plus controller and fault detector](Images/diagram_system.svg)

**How to read it.** Blue lines are water and dashed lines are signals.

1. The **pump** pushes water around the closed loop.
2. The water passes the **cold plates** of the servers and takes their heat.
3. The **dry cooler** gives heat to the outdoor air. Its fan is cheap, but the
   water cannot become colder than that air.
4. The **trim chiller** removes what is left when the air is too warm. It uses
   far more electricity than the fan.
5. The **buffer tank** stores cold water and smooths sudden changes, and the
   water returns to the pump.

The **controller** only chooses commands, mainly for the fan and the chiller
(the pump runs at a constant speed). The **fault detector** changes nothing: it
watches the measurements and raises an alarm when a part behaves unlike a
healthy one. Server load and outdoor air cannot be controlled.

| Component | Size | Modelled as |
|---|---|---|
| Servers | 200 × 360 to 720 W | power from utilization and temperature, one thermal mass |
| Pump | about 4.5 l/s at 25 m head | Simscape Fluids centrifugal pump |
| Dry cooler | 20 kW/K, 5 kW fan | conductance rises with fan speed, fan power with its cube |
| Trim chiller | 160 kW of cooling | minimum load 20 %, 120 s lag, efficiency from temperatures |
| Buffer tank | 2 m³ | thermal storage |

**Two limits must always hold:** servers at most **75 °C**, and supply water
between **25 and 32 °C** (not so cold that moisture condenses).

### How the quantities affect each other

| When | Then | So a good controller |
|---|---|---|
| server load rises | more heat, hotter chips | adds cooling before the limit is reached |
| outdoor air gets hotter | the dry cooler removes less, the chiller needs more electricity | uses the fan first, the chiller only for the rest |
| supply water is colder | the chiller works harder | does not cool more than needed |
| supply water is warmer | chips leak more and use more power | does not let the water drift too warm either |
| the fan runs faster | more heat removed, but fan power grows with the cube of speed | prefers moderate fan speed |
| the chiller is asked for less than 20 % | it cannot run that low: off, or 20 % | avoids switching it on and off often |
| the tank holds more water | temperatures change slowly | has time to act in advance |
| a component degrades | the controller compensates and temperatures still look normal | needs a separate fault detector |

<details>
<summary><b>The physics in two equations</b></summary>

Server power grows with utilization $u$ and, through leakage, with temperature
$T$. Hot chips use more power, so running warm saves chiller energy but costs
some server energy:

```math
P_{IT} = N \left[ P_{idle} + (P_{peak} - P_{idle})(2u - u^{1.4}) + k_2 \left( e^{k_3 T} - e^{k_3 T_{ref}} \right) \right]
```

The chiller works harder when the outdoor air is hot and the water must be cold:

```math
P_{chiller} = \frac{Q_{chiller}}{\mathrm{COP}}, \qquad
\mathrm{COP} = 0.52 \, \frac{T_{evap}}{\max(T_{cond} - T_{evap},\ 20)}
```

with temperatures in kelvin, $T_{evap} = T_{supply} - 5$ and $T_{cond} = T_{air} + 15$.
The factor 0.52 gives a COP of 2.96 at the standard rating point, the minimum
that ASHRAE 90.1 allows. Sources are in [literature.md](docs/literature.md).

</details>

<details>
<summary><b>The Simulink plant model</b></summary>

![Simulink plant model](Images/plant_model.png)

The picture is wide: click it to enlarge. Water flows from left to right and
returns along the bottom line.

| In the model | What it is |
|---|---|
| `PumpStation`, `ServerRack`, `DryCooler`, `TrimChiller` | one subsystem for each main component |
| `BufferTank`, `LoopResistance` | stored water, and the pressure drop of the pipes |
| `Reservoir`, `FluidSettings`, `Solver` | reference pressure, water properties and solver settings |
| `FlowSensor`, `ReturnSensor`, `SupplySensor` | flow rate, water after the servers, water back to the servers |
| Inputs 1 to 5 | server load, outdoor temperature, and commands for pump, fan and chiller |
| Outputs `out_...` | temperatures, flow, electric power and heat removed |
| `[ambient]`, `[T_supply]` | signal tags: the same name means connected, without a long wire |

</details>

## 📅 Test days

![Server load and outdoor temperature of the five scenarios](docs/results/scenarios.png)

| Day | What happens | What it tests |
|---|---|---|
| **S1** nominal | load 30 to 75 %, air 23.5 to 31.5 °C | normal operation |
| **S2** peak load | load 70 to 100 % | sustained high load |
| **S3** heat wave | air up to 35.5 °C | hot weather |
| **S4** load spike | 100 % from 13:00 to 14:00 | a sudden, unplanned step |
| **S5** worst case | S2 and S3 together, 100 % for three hours | everything at once |

## 🧠 Three controllers

All three act on the same plant, under the same limits, on the same days.

| | 🔘 Thermostat | 📈 PI | 🔮 MPC |
|---|---|---|---|
| Decides by | on/off around fixed water temperatures | how close a temperature is to its limit | planning the cheapest next hour with a model |
| Updates every | 60 s | 60 s | 300 s |
| Needs | one temperature | two temperatures | a model, four measurements, an optimiser |
| Role | the baseline of the brief | what smooth control alone gains | what a model and a forecast add |

### 🔘 Thermostat

The fan switches on above 27 °C supply water and off below 25 °C; the chiller
switches on above 30 °C and off below 28 °C, at 80 %. The setpoints were tuned by
a recorded search over 56 candidates, so the comparison is against a fair
baseline and not a careless one.

### 📈 PI

One PI loop follows whichever is closer to its setpoint: the supply water
(30.5 °C) or the servers (74.5 °C). Its output is used in stages, cheapest first:

![The PI output is used in stages: fan first, then chiller, then the rest of the fan](Images/diagram_pi.svg)

1. Two errors are computed: supply water minus 30.5 °C and server temperature
   minus 74.5 °C. The larger one counts, so the part closest to its limit
   decides.
2. The PI block turns that error into one number from 0 to 3, the amount of
   cooling needed.
3. **0 to 1** runs the fan, up to 60 %. **1 to 2** adds the chiller, from 0 to
   100 %. **2 to 3** uses the rest of the fan, when the chiller is already full.
4. The override cuts cooling when the supply water nears 25.5 °C, to stay above
   the lower limit.

### 🔮 Model predictive control

Every five minutes the controller predicts one hour ahead with a four state model
and picks the fan and chiller commands that use the least electricity while
keeping the limits.

![MPC cycle: measure, correct the model, optimise one hour ahead, apply the first command](Images/diagram_mpc.svg)

1. **Measure** the server, return and supply temperatures and the cooling power
   of the chiller.
2. **Correct** the model: the difference between what it predicted and what
   happened is added to the next predictions.
3. **Optimise** the fan and chiller commands for the next 12 steps of five
   minutes, using the forecast of server load and outdoor air. The forecast has
   errors on purpose, and unplanned load spikes are not in it.
4. **Apply** only the first command. Five minutes later, start again with fresh
   measurements.

<details>
<summary><b>What the optimiser minimises</b></summary>

```math
J = \sum_{k=1}^{12} \left( P_{chiller} + P_{fan} + P_{leak} \right) \Delta t
  + 3 \sum \Delta u_{fan}^2 + 10 \sum \Delta u_{chiller}^2 + 100\,\varepsilon + 100\,\varepsilon^2
```

subject to server temperature ≤ 74.5 °C (from 15 minutes ahead) and supply water
between 25.5 and 31.5 °C. The slack $\varepsilon$ softens the limits, and the
terms in $\Delta u$ discourage wearing changes of command. Built with `nlmpc` and
the Nonlinear MPC Controller block.

</details>

<details>
<summary><b>How good is the prediction model?</b></summary>

Five parameters of the water loop were fitted with `lsqnonlin` to 48 hours of
random commands. Error of predictions one hour ahead, on data not used for
fitting:

| Data | Server temperature (RMS) | Supply water (RMS) |
|---|---|---|
| Fit data (random steps) | 0.19 K | 0.15 K |
| Thermostat, S2 | 0.09 K | 0.13 K |
| Thermostat, S5 | 0.09 K | 0.12 K |

The errors are small partly because the plant is itself a simulation with a
similar structure. A real installation would be harder to model.

</details>

<details>
<summary><b>The Simulink controller</b></summary>

![Nonlinear MPC controller subsystem](Images/mpc_controller.png)

| In the model | What it does |
|---|---|
| `Hold1` to `Hold4`, `Unit1` to `Unit4` | read the measurements every 5 minutes and convert to °C and kW |
| `State` | the four values the model starts from |
| `forecast` | load and outdoor temperature, now and for the next 12 steps |
| `MPC` | the Nonlinear MPC Controller block, which chooses fan and chiller commands |
| `Disturbance`, `Parameters` | estimate the error of the model and hand it to the optimiser |
| `LastMove` | remembers the previous commands |
| `MinimumLoad` | the compressor is off or at least at 20 % |
| `PumpSpeed` | the pump runs at full speed |
| `[x]`, `[forecast]`, `[lastMove]` | signal tags used instead of long wires |

</details>

## 🔧 How MATLAB and Simulink are used

| Part of the work | Tools |
|---|---|
| Plant | Simulink, Simscape thermal liquid, Simscape Fluids centrifugal pump, MATLAB Function blocks |
| Thermostat and PI | Relay and Discrete PID Controller blocks |
| Prediction model | gray-box fit with `lsqnonlin` (Optimization Toolbox) |
| Predictive control | `nlmpc` and the Nonlinear MPC Controller block (Model Predictive Control Toolbox) |
| Running experiments | models built by script, `Simulink.SimulationInput` |
| Verification | `matlab.unittest` test suite |
| Demo | plain text Live Script |

## 🔗 How everything connects

![Build scripts, equipment data, load and weather and controller settings feed one closed loop simulation, whose metrics and studies become the results](Images/diagram_workflow.svg)

| Step | Scripts | Uses | Produces |
|---|---|---|---|
| Test days | `generateSampleProfiles`, `loadScenarios` | - | five CSV files in `data/sample/` |
| Models | `buildPlantModel`, `buildBaselineModel`, `buildPIModel`, `buildMPCModel` | equipment and controller parameters | four models in `Simulink/` |
| Tuning | `tuneBaseline`, `tunePI` | the closed loops | settings and their search history |
| Prediction model | `identifyCoolingModel` | plant simulations | fitted values in `coolingModelParameters`, validation table |
| One run | `runController` | a test day and a controller | time series and metrics |
| Comparison | `compareControllers`, `plotComparison`, `plotTemperatures`, `plotOverview` | all test days | tables and figures in `docs/results/` |
| Studies | `performanceEnvelope`, `sensitivityAnalysis`, `faultStudy` | repeated runs with changed equipment | tables and figures in `docs/results/` |
| Checks | `tests/` | models and functions | pass or fail |

`run_project` is the single entry point: the quick run compares the
controllers, and `run_project("full")` repeats the comparison and the studies.

Each controller model contains the **same plant model** as a referenced model,
so the three controllers are compared on identical equipment. During a run the
plant sends temperatures to the controller, and the controller returns pump, fan
and chiller commands, one sample later.

## 📊 Results

### Cooling energy

| Scenario | Thermostat kWh | PI kWh | MPC kWh |
|---|---|---|---|
| S1 nominal | 300 | 207 (−31 %) | 180 (−40 %) |
| S2 peak load | 329 | 242 (−27 %) | 220 (−33 %) |
| S3 heat wave | 461 | 330 (−28 %) | 296 (−36 %) |
| S4 load spike | 301 | 208 (−31 %) | 182 (−39 %) |
| S5 worst case | 487 | 368 (−25 %) | 343 (−30 %) |
| **Total** | **1878** | **1353 (−28 %)** | **1221 (−35 %)** |

![Cooling energy by controller and scenario](docs/results/comparison_energy.png)

### Temperatures

The worst case day: a heat wave with every server at full load from 13:00.

![Server temperature, supply water and cooling power on the worst case day](docs/results/comparison_temperatures.png)

The thermostat switches the chiller on and off all day, so the water swings by
several kelvin. PI and MPC hold it steady, and the MPC keeps it warmer while the
load is low. All stay under 75 °C. The better controllers run the servers warmer
on purpose, so they keep **less margin** than the thermostat.

### Performance envelope

How many servers can the same cooling equipment keep within limits? The factor
is relative to the design (200 servers, 144 kW); the peak IT load is in brackets.

| Controller | S2 peak load | S5 worst case |
|---|---|---|
| Thermostat | 1.11 (160 kW) | 1.08 (155 kW) |
| PI | 1.53 (220 kW) | 1.28 (185 kW) |
| MPC, no forecast | 1.56 (225 kW) | 1.30 (187 kW) |
| MPC, forecast | 1.56 (225 kW) | 1.30 (187 kW) |

**Yes, the envelope grows:** about 40 % more IT load on a normal peak day and
21 % more in the worst case. The thermostat gives up while the chiller still has
capacity left. PI runs into the limit of the chiller itself, and the MPC ends
within 3 % of PI. The first hour of each run is not counted, because the run
starts from an assumed state.

### Carbon footprint

With Indonesia's grid factor of 0.680 kg CO₂ per kWh, repeating the nominal day
for a year, the MPC would avoid about **29 t CO₂** compared with the thermostat
and **6 t** compared with PI.

### What surprised us

- 💡 **Most of the gain needs no model.** Plain PI already gives 28 of the 35
  points. Replacing on/off switching is the first thing worth doing.
- 🔭 **The forecast adds almost nothing** on this plant: no forecast, an imperfect
  one and a perfect one give the same energy. We suspected that the 2 m³
  tank stores too little cold, so we tried 10 m³: over the five days the forecast
  saved 0.1 % (`tankStudy`, first hour not counted). The small tank does not
  explain it at this one hour horizon.
- 🩹 **MPC needs to correct its model.** Without the correction, servers that were
  10 % worse than assumed meant 1072 minutes over the limit on S5. With it: 0.
- 📉 **Total carbon falls far less than cooling energy**, because the servers
  themselves use most of the electricity.

<details>
<summary><b>Sensitivity: what if our assumptions are wrong?</b></summary>

One plant parameter is changed at a time. No controller is retuned, and the MPC
keeps its original model. Days S1 and S5 together, as *kWh / minutes outside*:

| Change in the plant | Thermostat | PI | MPC |
|---|---|---|---|
| none | 787 / 0 | 574 / 0 | 523 / 0 |
| chiller efficiency −33 % | 1022 / 0 | 796 / 0 | 716 / 0 |
| chiller efficiency +33 % | 670 / 0 | 463 / 0 | 426 / 0 |
| dry cooler 30 % smaller | 849 / 0 | 650 / 4 | 606 / 7 |
| dry cooler 30 % larger | 749 / 0 | 517 / 0 | 467 / 0 |
| dry cooler fan power ×2 | 1027 / 0 | 625 / 0 | 582 / 0 |
| server thermal resistance −10 % | 789 / 0 | 572 / 0 | 510 / 0 |
| server thermal resistance +10 % | 788 / **685** | 656 / 0 | 617 / 0 |

The ranking by energy never changes. The **size** of the savings depends strongly
on the assumed chiller efficiency and fan power.

</details>

Full discussion: [docs/evaluation.md](docs/evaluation.md).

## 🩺 Fault detection

A good controller has a side effect: it **hides faults**. A fouled dry cooler
does not raise temperatures, because the fan and chiller simply work harder. The
electricity bill grows and no alarm sounds.

Our detector compares each component with how it behaves when healthy:

| Component | Watches | A change means |
|---|---|---|
| Pump | water flow at full speed | wear or blockage |
| Dry cooler | heat rejected per degree above the outdoor air | fouling |
| Chiller | power used compared with the power expected | lost efficiency |
| Server cooling path | temperature drop from server to water per watt | poor thermal contact |

![With a fouled dry cooler, only the dry cooler indicator leaves the healthy band](docs/results/fault_detection.png)

Tested with sensor noise, four fault types at two sizes, on all five days:

| Fault | Detected | Median time to alarm |
|---|---|---|
| Dry cooler −15 % / −30 % | 10 of 10 | 2.0 h / 1.0 h |
| Pump speed −8 % / −15 % | 10 of 10 | 1.0 h / 1.0 h |
| Chiller efficiency −10 % / −20 % | 10 of 10 | 2.3 h / 2.3 h |
| Server contact resistance +8 % / +15 % | 10 of 10 | 1.1 h / 1.1 h |
| Healthy days | 0 false alarms in 3 | – |

> [!NOTE]
> These results are **much better than a real plant would give**: the detector
> knows the equations of the simulated equipment, the noise is small and there is
> no sensor drift. It detects faults; it does not predict when one will happen. A
> pump fault sometimes raises a second alarm.

Method and limits: [docs/fault-detection.md](docs/fault-detection.md).

## 💡 What is new here

- **Three levels instead of two.** A tuned PI sits between the thermostat and
  MPC, so we can see what smooth control gives and what prediction adds: 28 of
  the 35 points of energy saving already come from PI.
- **A fair baseline.** The thermostat setpoints were searched, not guessed.
- **A forecast with errors.** It also misses unplanned load spikes, and we
  report the honest answer: here the forecast adds almost nothing.
- **A controller that survives a wrong model.** The prediction error is
  estimated from measurements and corrected while running.
- **Faults found while the controller hides them.** The detector compares each
  component with its healthy behaviour, not the temperatures with their limits.

## 🚀 Getting started

### Requirements

Developed and tested with **MATLAB R2026b**.

- MATLAB and Simulink
- Simscape and **Simscape Fluids**
- Model Predictive Control Toolbox (needs Control System Toolbox)
- Optimization Toolbox

### Run it in three steps

```bash
git clone https://github.com/JhonsJSSimatupang/Optimal-Data-Center-Cooling.git
```

Open the cloned folder in MATLAB, then:

```matlab
addpath MATLAB
run_project            % quick run, about 3 to 6 minutes
```

**Expected:** a table with the thermostat and PI on all five days and the MPC on
the nominal day. `timeOutside_min` is 0 in every row, and the cooling energy of
the nominal day is about:

| Controller | `coolingEnergy_kWh` on S1 |
|---|---|
| `baseline` | 300 |
| `pi` | 207 |
| `mpc_forecast` | 180 |

### More things to try

| To do this | Run |
|---|---|
| 🎬 Guided demo: three controllers and a hidden fault | open `MATLAB/coolingDemo.m` and run it section by section |
| 🩺 Fault detection study | `faultStudy` |
| 🧪 Unit tests (17, a few minutes) | `runtests('tests')` |
| 🔁 Comparison, envelope, sensitivity, faults and figures (a few hours) | `run_project("full")` |
| 🎚️ Repeat the tuning searches | `tuneBaseline`, `tunePI` |
| 🧮 Refit the prediction model | `identifyCoolingModel` |
| 🏗️ Rebuild the Simulink models from scripts | `buildPlantModel`, `buildBaselineModel`, `buildPIModel`, `buildMPCModel` |

<details>
<summary><b>Troubleshooting</b></summary>

| Symptom | What to do |
|---|---|
| `Undefined function 'run_project'` | run `addpath MATLAB` from the repository root |
| Message `Zero weights are applied to one or more OVs...` | expected during MPC runs; not an error |
| The first run is slow | Simulink compiles the models once; later runs are faster |
| A block or function is missing | run `ver` and compare with the requirements above |

</details>

## 📂 Repository map

```text
Optimal-Data-Center-Cooling/
│
├── README.md                          this page
├── LICENSE                            MIT licence
├── .gitignore                         files that are not committed
│
├── MATLAB/                            all source code
│   │
│   │   ── Start here ──
│   ├── run_project.m                  one entry point: quick run or full run
│   ├── coolingDemo.m                  guided demo (Live Script)
│   │
│   │   ── Settings ──
│   ├── plantParameters.m              equipment of the cooling plant
│   ├── baselineParameters.m           thermostat settings
│   ├── piParameters.m                 PI settings
│   ├── mpcParameters.m                MPC settings
│   ├── coolingModelParameters.m       fitted values of the prediction model
│   │
│   │   ── Build the Simulink models ──
│   ├── buildPlantModel.m              the plant, with the water loop
│   ├── buildClosedLoop.m              shared frame around the plant
│   ├── buildBaselineModel.m           thermostat model
│   ├── buildPIModel.m                 PI model
│   ├── buildMPCModel.m                MPC model
│   │
│   │   ── Test days ──
│   ├── generateSampleProfiles.m       create server load and weather
│   ├── loadScenarios.m                read the five test days
│   ├── scaleITLoad.m                  more or fewer servers, same cooling
│   │
│   │   ── Run a simulation ──
│   ├── runController.m                run one controller by name
│   ├── simulatePlant.m                plant only, with given commands
│   ├── simulateClosedLoop.m           shared closed loop run
│   ├── simulateBaseline.m             run with the thermostat
│   ├── simulatePI.m                   run with PI
│   ├── simulateMPC.m                  run with MPC
│   ├── runOpenLoop.m                  all days with fixed commands
│   ├── runBaseline.m                  all days with the thermostat
│   ├── logsToTable.m                  model outputs to a table
│   ├── computeMetrics.m               energy, carbon, temperatures, starts
│   │
│   │   ── Predictive control ──
│   ├── identifyCoolingModel.m         fit and check the prediction model
│   ├── coolingModel.m                 prediction model (four states)
│   ├── mpcStateFunction.m             one prediction step
│   ├── mpcCost.m                      electricity to be minimised
│   ├── mpcConstraints.m               temperature limits
│   ├── createMPC.m                    assemble the nonlinear MPC
│   ├── makePreview.m                  forecast of load and weather
│   ├── estimateDisturbance.m          correct the model while running
│   │
│   │   ── Tuning and studies ──
│   ├── tuneBaseline.m                 search thermostat settings
│   ├── tunePI.m                       search PI settings
│   ├── compareControllers.m           all controllers on all days
│   ├── performanceEnvelope.m          largest IT load within the limits
│   ├── sensitivityAnalysis.m          wrong equipment assumptions
│   ├── tankStudy.m                    forecast value with other buffer tanks
│   │
│   │   ── Fault detection ──
│   ├── healthIndicators.m             one indicator per component
│   ├── calibrateFaultDetector.m       healthy values and alarm thresholds
│   ├── detectFaults.m                 watch one run
│   ├── faultStudy.m                   healthy and faulty runs
│   │
│   │   ── Figures ──
│   ├── plotControlResults.m           one run: temperatures, commands, power
│   ├── plotComparison.m               energy and carbon of all controllers
│   ├── plotTemperatures.m             worst case day side by side
│   └── plotOverview.m                 summary figures on this page
│
├── Simulink/
│   ├── dataCenterPlant.slx            plant, used by the three below
│   ├── baselineControl.slx            plant + thermostat
│   ├── piControl.slx                  plant + PI
│   └── mpcControl.slx                 plant + MPC
│
├── data/sample/                       the five test days (time, load, air temperature)
│   ├── s1_nominal.csv
│   ├── s2_peak_load.csv
│   ├── s3_heat_wave.csv
│   ├── s4_load_spike.csv
│   └── s5_worst_case.csv
│
├── tests/                             17 unit tests
│   ├── testPlantModel.m               plant physics and limits (5)
│   ├── testBaseline.m                 thermostat (2)
│   ├── testControllers.m              PI and MPC (7)
│   ├── testFaultDetection.m           fault detector (3)
│   └── smokeTestSimscapeFluids.m      check that the toolbox works
│
├── docs/
│   ├── model.md                       plant model and its checks
│   ├── scenarios.md                   test days, limits, metrics
│   ├── baseline.md                    thermostat and its tuning
│   ├── controllers.md                 PI, prediction model and MPC
│   ├── evaluation.md                  comparison, envelope, carbon, sensitivity
│   ├── fault-detection.md             finding degraded components
│   ├── literature.md                  sources and assumptions
│   ├── requirements.md                competition rules and status
│   ├── genai-log.md                   how generative AI was used
│   ├── next-steps.md                  open work and ideas
│   ├── plan.md                        work plan
│   ├── video-script.md                draft script of the video
│   ├── panduan-tim.md                 team guide (in Indonesian)
│   │
│   └── results/                       written by the scripts
│       ├── comparison.csv             all controllers on all days
│       ├── openloop_metrics.csv
│       ├── baseline_metrics.csv
│       ├── pi_metrics.csv
│       ├── mpc_no_forecast_metrics.csv
│       ├── mpc_forecast_metrics.csv
│       ├── mpc_perfect_metrics.csv
│       ├── baseline_tuning.csv        search history
│       ├── pi_tuning.csv              search history
│       ├── model_validation.csv       error of the prediction model
│       ├── envelope_baseline.csv
│       ├── envelope_pi.csv
│       ├── envelope_mpc_no_forecast.csv
│       ├── envelope_mpc_forecast.csv
│       ├── sensitivity_baseline.csv
│       ├── sensitivity_pi.csv
│       ├── sensitivity_mpc_forecast.csv
│       ├── fault_detection.csv
│       ├── overview.png               summary of the results
│       ├── scenarios.png              the five test days
│       ├── comparison_energy.png
│       ├── comparison_temperatures.png
│       ├── fault_detection.png
│       ├── openloop_worst_case.png
│       ├── baseline_worst_case.png
│       ├── pi_worst_case.png
│       ├── mpc_no_forecast_worst_case.png
│       ├── mpc_forecast_worst_case.png
│       └── mpc_perfect_worst_case.png
│
└── Images/
    ├── diagram_system.svg             water loop, controller, fault detector
    ├── diagram_workflow.svg           how the parts connect
    ├── diagram_pi.svg                 how PI works
    ├── diagram_mpc.svg                how MPC works
    ├── plant_model.png                Simulink plant
    ├── baseline_model.png             Simulink thermostat model
    ├── pi_model.png                   Simulink PI model
    ├── mpc_model.png                  Simulink MPC model
    └── mpc_controller.png             inside the MPC controller
```

| Read this | For |
|---|---|
| [model.md](docs/model.md) | the plant model and its checks |
| [baseline.md](docs/baseline.md) | the thermostat and its tuning |
| [controllers.md](docs/controllers.md) | PI, prediction model and MPC |
| [evaluation.md](docs/evaluation.md) | comparison, envelope, carbon, sensitivity |
| [fault-detection.md](docs/fault-detection.md) | finding degraded components |
| [scenarios.md](docs/scenarios.md) | test days, limits, metrics |
| [literature.md](docs/literature.md) | sources and assumptions |
| [genai-log.md](docs/genai-log.md) | how generative AI was used |
| [next-steps.md](docs/next-steps.md) | open work and ideas |
| [requirements.md](docs/requirements.md) | competition rules and status |

## 🤖 Generative AI usage

This project was built with **Claude Code** and the **MATLAB MCP Server**, under
the direction of the team. The AI could run MATLAB itself, read the errors and
results, and fix its own code.

| Task | What the AI did |
|---|---|
| Requirements and research | read the competition rules and the brief, collected sources for parameter values |
| Modelling | wrote the scripts that build the Simulink models and the Simscape Fluids loop |
| Control | built and tuned the thermostat and PI, fitted the prediction model, built the MPC |
| Verification | wrote and ran the tests, the sensitivity analysis and the fault study |
| Documentation | wrote the documents, figures, demo and video script draft |

**It also got things wrong, and testing caught it:**

| Mistake | Caught by | Fixed by |
|---|---|---|
| Chiller less efficient than the legal minimum | checking ASHRAE 90.1 | correcting it and recalculating everything |
| MPC overheated the servers when its model was slightly wrong | sensitivity analysis | correcting the model from measurements |
| MPC capacity reported as lower than PI | a result that made no sense | excluding a start-up overshoot |

The full record, including what a team member still has to review, is in
[docs/genai-log.md](docs/genai-log.md).

## 🚧 Limitations

- **Simulation only.** No validation against a real data centre or its data.
- **Synthetic load and weather**, shaped on Jakarta temperature statistics.
- **Several equipment sizes are assumptions**, tagged `[A]` in the parameters.
- **All servers are one lumped thermal mass**, so load placement cannot be studied.
- **The MPC model was fitted to the plant it controls**, and MPC settings were
  chosen by hand while thermostat and PI settings were searched.
- **The test days are also the days the controllers were developed on.**

Ideas for removing these limits are in [next-steps.md](docs/next-steps.md).

## 📘 Glossary

| Term | Meaning |
|---|---|
| Cold plate | metal plate on a chip with water flowing through it |
| Dry cooler | radiator with a fan that cools water with outdoor air |
| Trim chiller | refrigeration machine that removes the remaining heat |
| COP | heat removed per unit of electricity; higher is better |
| PI | proportional-integral control: react to the error and its history |
| MPC | model predictive control: plan ahead with a model, apply the first step, repeat |
| Partial PUE | (server energy + cooling energy) / server energy; 1.0 would mean cooling costs nothing |
| Performance envelope | the largest IT load the same equipment can carry within the limits |
| Chiller start | the compressor switching on; many starts wear it out |

## 👥 Team

- JHONS JANNER SAMUEL .S
- Ezra
- Muhamad Al Fatih

## 📚 Key references

- X. Fan, W.-D. Weber, L. A. Barroso, [Power provisioning for a warehouse-sized computer](https://www.barroso.org/publications/PowerProvisioning.pdf), ISCA 2007
- M. Zapater et al., [Leakage and temperature aware server control](https://www.bu.edu/peaclab/files/2014/03/zapater_DATE13.pdf), DATE 2013
- N. Lazic et al., [Data center cooling using model-predictive control](https://papers.neurips.cc/paper_files/paper/2018/file/059fdcd96baeb75112f09fa1dcc740cc-Paper.pdf), NeurIPS 2018
- [Our World in Data: carbon intensity of electricity, Indonesia](https://ourworldindata.org/grapher/carbon-intensity-electricity?country=~IDN)

The complete list, with what was taken from each, is in [literature.md](docs/literature.md).

## 📄 License

[MIT](LICENSE) · [Challenge Project Hub](https://github.com/mathworks/MATLAB-Simulink-Challenge-Project-Hub) ·
[Discussion for project #196](https://github.com/mathworks/MATLAB-Simulink-Challenge-Project-Hub/discussions/27)
