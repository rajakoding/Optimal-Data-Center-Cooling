# Component Fault Detection

The project brief names predicting component failures as an advanced step. This
part covers the first half of that: **detecting and locating a degraded
component while the controller still hides it**. It does not predict when a
component will fail.

## Why it is needed

A feedback controller compensates for a fault. With a fouled dry cooler the
temperatures stay normal and only the electricity bill rises, so a temperature
alarm says nothing until the equipment can no longer keep up.

## Method

`MATLAB/healthIndicators.m` computes one physical indicator per component from
signals a plant could measure:

| Component | Indicator | Healthy value |
|---|---|---|
| Pump | coolant mass flow at full pump command | constant |
| Dry cooler | heat rejected per kelvin above outdoor air, divided by the design fan curve | constant |
| Chiller | electrical power divided by the power expected from cooling, temperatures and design efficiency | constant |
| Server cooling path | temperature drop from servers to water per watt | constant |

`MATLAB/calibrateFaultDetector.m` takes the healthy value and the alarm
threshold (twice the largest healthy deviation, at least 3 %) from healthy runs
of scenarios S1 and S2. `MATLAB/detectFaults.m` averages each deviation over
about one hour and raises an alarm when it exceeds the threshold.

## Test

`MATLAB/faultStudy.m` runs the PI controller with four kinds of fault at two
sizes on all five scenarios. Sensor noise is added: 0.1 K on water and server
temperatures, 0.2 K on air, 1 % on flow, power and heat. Healthy runs of S3, S4
and S5, not used for calibration, check for false alarms.

| Case | Detected | Runs with another alarm | Median time to alarm | Minutes outside limits |
|---|---|---|---|---|
| Healthy (S3–S5) | – | 0 of 3 | – | 0 |
| Dry cooler conductance −15 % | 5 of 5 | 0 | 2.0 h | 0 |
| Dry cooler conductance −30 % | 5 of 5 | 0 | 1.0 h | 4 |
| Pump speed −8 % | 5 of 5 | 2 | 1.0 h | 0 |
| Pump speed −15 % | 5 of 5 | 1 | 1.0 h | 16 |
| Chiller efficiency −10 % | 5 of 5 | 0 | 2.3 h | 0 |
| Chiller efficiency −20 % | 5 of 5 | 0 | 2.3 h | 0 |
| Server contact resistance +8 % | 5 of 5 | 0 | 1.1 h | 22 |
| Server contact resistance +15 % | 5 of 5 | 0 | 1.1 h | 482 |

"Minutes outside limits" is the total over the five days. Most faults leave no
or almost no trace in the temperatures and are still found. The largest server
fault is the exception: at full load no coolant temperature within the limits
keeps the servers below 75 °C, so it shows up there as well.

![Deviation of each component with a fouled dry cooler](results/fault_detection.png)

A pump fault changes the flow that other indicators depend on, so it sometimes
raises a second alarm. When the pump alarm is active, check the pump first.

## Limits

These results are **much better than a real plant would give**:

- The detector uses the same equipment equations as the simulated plant. The
  chiller indicator in particular matches the plant formula exactly.
- Noise is random and small; there is no sensor bias or drift.
- Each fault is present from the start of the day and stays constant.
- One fault at a time.
- The time to alarm includes a warm-up of one hour of valid samples.

The next step would be to fit the healthy curves to measured data and to follow
each indicator over weeks, which is what predicting a failure would need.
