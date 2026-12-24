# Continuous and Predictive Controllers

The thermostatic baseline is described in [baseline.md](baseline.md). Results of
all controllers are in [evaluation.md](evaluation.md).

All controllers act on the same plant, respect the same limits and receive
temperatures that are one minute old. The pump runs at command 1 in all of them.

## PI controller (no forecast)

`Simulink/piControl.slx`, built by `MATLAB/buildPIModel.m`.

![PI model](../Images/pi_model.png)

Labels in square brackets are Goto and From tags: two labels with the same name
are one connection. They keep feedback wires from crossing the diagram.

A PI controller acts on whichever is closer to its setpoint: coolant supply or
server temperature. Update period 60 s. Its output from 0 to 3 is split:

| Output | Actuator |
|---|---|
| 0 to 1 | dry cooler fan, from 0 up to 0.6 |
| 1 to 2 | chiller, from 0 to 1 |
| 2 to 3 | rest of the fan, from 0.6 to 1, only when the chiller is at full load |

An override lowers the output when the supply temperature approaches 25.5 °C, so
that cooling the servers never pushes the coolant under its 25 °C limit.

Purpose: it modulates continuously but knows nothing about the future or the
plant. Comparing against it separates the gain of smooth modulation from the gain
of a model and a forecast.

Tuned by `MATLAB/tunePI.m` with the same scenarios and ranking as the baseline
(history in `results/pi_tuning.csv`):

| Setting | Value |
|---|---|
| Supply setpoint | 30.5 °C |
| Server setpoint | 74.5 °C |
| Gain `Kp` | 0.3 per K |
| Integral time `Ti` | 1500 s |
| Fan command before the chiller starts | 0.6 |

Beyond the search grid, a server setpoint of 74.8 °C or `Ti` of 3000 s saved less
than 0.03 % more carbon and was not adopted. A gain of 0.05, a supply setpoint of
31.8 °C or a first fan stage of 0.4 broke the limits.

The fan reserve and the supply override were added after tuning, to cope with a
saturated chiller. They do not change the totals of the tuned setting on the five
scenarios. The 25.5 °C of the override is an assumption, not a tuned value.

## Control-oriented model

`MATLAB/coolingModel.m` is a four state model: server temperature, coolant
temperature after the cold plates, coolant supply temperature, and chiller
cooling. Server power, fan conductance and chiller lag are the plant equations.
Five parameters that describe the coolant loop were fitted by
`MATLAB/identifyCoolingModel.m` to 48 h of plant simulation with random commands.

Error of predictions one hour ahead (RMS), on data not used for fitting:

| Data | Server | Supply |
|---|---|---|
| Fit data (random steps) | 0.19 K | 0.15 K |
| Baseline, S2 | 0.09 K | 0.13 K |
| Baseline, S5 | 0.09 K | 0.12 K |

The errors are small partly because the plant is itself a simulation with a
similar lumped structure. A real installation would be harder to model.

## Model predictive controller

`Simulink/mpcControl.slx`, built by `MATLAB/buildMPCModel.m`, uses the
**Nonlinear MPC Controller** block of Model Predictive Control Toolbox.

![MPC model](../Images/mpc_model.png)

| Item | Choice |
|---|---|
| Update period | 300 s |
| Horizon | 12 steps (1 h), 6 moves |
| Manipulated | fan and chiller commands, 0 to 1 |
| Measured disturbances | server utilization and outdoor temperature, with preview |
| Cost | chiller, fan and server leakage energy, plus a penalty on command changes |
| Limits (soft) | server ≤ 74.5 °C, supply 25.5 to 31.5 °C |

The chiller cannot run below 20 % load. The optimiser treats the command as
continuous and the plant's rule is applied to its output.

The load in the server cost matters: warmer coolant saves chiller energy but
raises leakage power, so the controller trades one against the other.

### Three forecasts

`MATLAB/makePreview.m` builds what the controller sees:

| Name | Future load and weather |
|---|---|
| No forecast | present values held constant |
| Forecast | planned load with a 5 % error and weather with a 1 K error, corrected by the difference measured now |
| Perfect | true values (upper bound, not realistic) |

The three give almost the same energy (1221.0, 1221.0 and 1220.7 kWh over the
five scenarios), so on this plant the preview is not what saves energy.

### Correcting model error

`MATLAB/estimateDisturbance.m` compares, every period, the measured temperatures
with what the model predicted from the previous measurement and command. The
filtered difference (gain 0.3, `mpcParameters.disturbanceGain`) is added to every
predicted step, so a wrong model no longer leaves a steady offset. With server
thermal resistance 10 % above the assumption, scenario S5 went from 1072 minutes
outside the limits with the correction off to 0 minutes with it on.

![MPC controller subsystem](../Images/mpc_controller.png)

### Design problems that were solved

| Symptom | Cause | Fix |
|---|---|---|
| Commands stuck at 100 % | clipping in the model removed the slope at the upper limit | clip only at zero |
| Poor predictions inside the optimiser | a 300 s trapezoidal step is too long for a 60 s dynamic | discrete model with five Runge-Kutta steps |
| Commands oscillating when the server limit is active | the limit was also enforced 5 and 10 minutes ahead, where the commands can hardly act | server limit from 15 minutes ahead |
| Server over the limit for 34 min in the load spike | the forecast assumed an unplanned spike would end within 5 minutes | add the presently measured forecast error to the whole horizon |

### Limits of this controller

- Settings (margins, penalties, horizon) were chosen by hand in short tests. They
  were **not** searched systematically like those of the baseline and PI.
- The model error correction handles a steady offset. It does not learn the
  model, and it has been checked on the cases in the sensitivity analysis only.
- It uses the server temperature, coolant temperatures and chiller cooling as
  measurements. All would need sensors in a real plant.
