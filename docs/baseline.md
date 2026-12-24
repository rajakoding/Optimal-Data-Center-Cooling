# Baseline: Thermostatic Controller

> ⚠️ **Results are being recalculated. Do not quote the numbers below.** They were
> produced before two changes: the chiller efficiency was corrected (0.30 to 0.52
> of the Carnot COP) and the MPC gained a correction for model error.

`Simulink/baselineControl.slx`, built by `MATLAB/buildBaselineModel.m`.

![Baseline model](../Images/baseline_model.png)

## Control law

Updated every 60 s from the coolant supply temperature:

| Actuator | Rule | Tuned value |
|---|---|---|
| Pump | constant speed | command 1.0 |
| Dry cooler fan | on above `setpoint + h`, off below `setpoint - h` | 26 °C, command 1.0 |
| Chiller | same rule, one stage | 29 °C, command 0.8 |
| Hysteresis `h` | both thermostats | 1 K |

## Tuning

`MATLAB/tuneBaseline.m` runs a coordinate search over all five scenarios.
Candidates are ranked by time outside limits, then chiller starts above 48 per
day, then total carbon. Values beyond the edges of the search grid were also
tried; none did better. The history of 52 candidates is in
`results/baseline_tuning.csv`.

A coordinate search does not guarantee the global optimum.

## Results

`MATLAB/runBaseline.m` produces `results/baseline_metrics.csv`.

| Scenario | Max server °C | Cooling energy kWh | Partial PUE | Total kg CO₂ | Chiller starts |
|---|---|---|---|---|---|
| S1 nominal | 70.2 | 397.5 | 1.141 | 2195 | 41 |
| S2 peak load | 73.9 | 441.3 | 1.134 | 2545 | 48 |
| S3 heat wave | 69.8 | 679.3 | 1.240 | 2387 | 43 |
| S4 load spike | 73.7 | 399.7 | 1.141 | 2206 | 41 |
| S5 worst case | 73.6 | 724.0 | 1.219 | 2738 | 39 |

No scenario leaves the temperature limits.

![Baseline, worst case](results/baseline_worst_case.png)

## Where a better controller can gain

- The chiller cycles on and off, so the supply swings by about 3 to 4 K and the
  setpoint has to sit well below the 32 °C limit.
- The fan runs at full speed all day, and so does the pump.

## Note for the comparison

Part of any gain over this baseline will come from **continuous modulation**
rather than from **prediction**. To show the value of prediction, the predictive
controller should also be compared with a continuous controller that has no
forecast (for example PI).
