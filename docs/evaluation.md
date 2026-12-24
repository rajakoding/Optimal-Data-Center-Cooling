# Evaluation

All numbers are simulation results of this model with synthetic load and weather
profiles. They are **not** measurements of a real data centre. Controllers are
described in [baseline.md](baseline.md) and [controllers.md](controllers.md),
scenarios and metrics in [scenarios.md](scenarios.md).

Reproduce with `run_project("full")`.

## Summary

Totals over the five scenarios (five simulated days):

| Controller | Cooling energy kWh | Cooling kg CO₂ | Total kg CO₂ | Minutes outside limits | Chiller starts |
|---|---|---|---|---|---|
| Thermostatic baseline | 1878 | 1278 | 11550 | 0 | 212 |
| PI, no forecast | 1353 (−28 %) | 920 | 11203 (−3.0 %) | 0 | 75 |
| MPC, no forecast | 1221 (−35 %) | 831 | 11119 (−3.7 %) | 0 | 31 |
| MPC, forecast with errors | 1221 (−35 %) | 831 | 11119 (−3.7 %) | 0 | 32 |
| MPC, perfect forecast | 1221 (−35 %) | 830 | 11118 (−3.7 %) | 0 | 31 |

![Cooling energy](results/comparison_energy.png)

## What the results say

1. **The MPC uses 35 % less cooling energy than the thermostat** and 10 % less
   than PI, with all temperatures inside their limits.
2. **Total carbon falls much less, 3.7 %**, because the servers use most of the
   electricity and no cooling controller changes their useful load.
3. **The forecast adds nothing here.** Without forecast, with an imperfect one and
   with a perfect one the MPC saves the same. The gain comes from using a model of
   the plant, not from looking ahead. A likely reason is that the 2 m³ buffer
   stores too little cold for pre-cooling to matter; this has not been tested.
4. **28 of the 35 points already come from plain continuous control** (PI), so
   replacing on/off switching is the first thing worth doing.
5. **Chiller starts drop from 212 to 75 (PI) and 31 (MPC)**, which means less wear.
   Wear is not part of the energy figures.

## Temperature regulation

| Scenario | Baseline max server °C | PI | MPC (forecast) |
|---|---|---|---|
| S1 nominal | 70.2 | 70.8 | 71.9 |
| S2 peak load | 73.9 | 74.5 | 74.6 |
| S3 heat wave | 69.8 | 70.8 | 71.9 |
| S4 load spike | 73.7 | 74.6 | 74.5 |
| S5 worst case | 73.6 | 74.6 | 74.5 |

The limit is 75 °C. The better controllers run the servers warmer on purpose, so
they keep less margin than the baseline.

![Temperatures and power on the worst case day](results/comparison_temperatures.png)

The thermostat switches the chiller on and off all day, so the coolant swings by
several kelvin. PI and MPC hold it steady, and the MPC keeps it warmer while the
load is low.

## Performance envelope

Largest number of servers, as a factor of the design (200 servers, 144 kW IT
peak), that stays inside all limits over a day. The peak IT load is in brackets.
Cooling equipment and controller settings are unchanged, and the MPC is told the
number of servers.

| Controller | S2 peak load | S5 worst case |
|---|---|---|
| Thermostatic baseline | 1.11 (160 kW) | 1.08 (155 kW) |
| PI | 1.53 (220 kW) | 1.28 (185 kW) |
| MPC, no forecast | 1.56 (225 kW) | 1.30 (187 kW) |
| MPC, forecast | 1.56 (225 kW) | 1.30 (187 kW) |

The first hour of each run is not counted: the run starts from an assumed state,
and a short overshoot while it settles says nothing about capacity. The factor is
found by bisection to within 0.02.

- **The thermostat gives up early for lack of control, not equipment.** Just above
  its limit, the servers pass 75 °C while the chiller still has capacity left.
- **PI reaches the limit of the equipment.** Just above its limit, the chiller is
  at full capacity in every minute that the servers are too hot.
- **MPC adds little here:** 1.5 to 2.5 % more IT load than PI, and the forecast
  adds nothing.

## Carbon footprint

Grid factor 0.680 kg CO₂ per kWh (Indonesia). If every day were the nominal day
S1, the MPC would avoid about **29 t CO₂ per year** compared with the thermostat
and about 6 t compared with PI, for a system with 144 kW of peak server power.
This only illustrates the size; real years do not repeat one day.

## Sensitivity: when the assumptions are wrong

One plant parameter is changed at a time. No controller is retuned, and the MPC
keeps its original model. Scenarios S1 and S5 together.

| Change in the plant | Baseline: kWh / min outside | PI | MPC |
|---|---|---|---|
| none | 787 / 0 | 574 / 0 | 523 / 0 |
| chiller efficiency −33 % | 1022 / 0 | 796 / 0 | 716 / 0 |
| chiller efficiency +33 % | 670 / 0 | 463 / 0 | 426 / 0 |
| dry cooler 30 % smaller | 849 / 0 | 650 / 4 | 606 / 7 |
| dry cooler 30 % larger | 749 / 0 | 517 / 0 | 467 / 0 |
| dry cooler fan power ×2 | 1027 / 0 | 625 / 0 | 582 / 0 |
| server thermal resistance −10 % | 789 / 0 | 572 / 0 | 510 / 0 |
| server thermal resistance +10 % | 788 / **685** | 656 / 0 | 617 / 0 |

- **PI and MPC stay within limits, apart from a few minutes with the smaller dry
  cooler.** Feedback from the measurements is enough to absorb these errors.
- **The thermostat fails when the servers run hotter**: its setpoints are fixed
  and it never looks at the server temperature.
- **The MPC needs its correction for model error.** An earlier version without
  it spent hundreds of minutes outside the limits in two of these cases. With
  thermal resistance +10 %, scenario S5 alone goes from 1072 minutes outside
  with the correction off to 0 with it on.
- The ranking by energy stays the same in all cases, but the size of the savings
  depends strongly on the assumed chiller efficiency and fan power.

## Component faults

A controller that copes with a fault also hides it. A detector that compares each
component with its healthy behaviour finds faulty pumps, dry coolers, chillers
and server cooling paths while the temperatures still look normal. See
[fault-detection.md](fault-detection.md).

## Trade-offs

| | Thermostat | PI | MPC |
|---|---|---|---|
| Energy | most | less | least |
| Copes with a wrong assumption | not with hotter servers | yes | yes, with the correction |
| Needs | one temperature | two temperatures | a plant model, four measurements, an optimiser |
| Effort to set up | low | low | high |

## Limits of this evaluation

- The MPC model was fitted to the same simulated plant that it controls.
- MPC settings were chosen by hand, baseline and PI settings were searched.
- Several design problems of the MPC and the PI were found on these scenarios and
  fixed on them, so the scenarios are not an untouched test set. The correction
  for model error was added after this sensitivity analysis showed the failure.
- Equipment data is partly assumed, the servers are lumped into one mass, and
  chiller start costs are not modelled.
