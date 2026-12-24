# Evaluation

> ⚠️ **Results are being recalculated. Do not quote the numbers below.** They were
> produced before two changes: the chiller efficiency was corrected (0.30 to 0.52
> of the Carnot COP) and the MPC gained a correction for model error.

All numbers are simulation results of this model with synthetic load and weather
profiles. They are **not** measurements of a real data centre. Controllers are
described in [baseline.md](baseline.md) and [controllers.md](controllers.md),
scenarios and metrics in [scenarios.md](scenarios.md).

Reproduce with `run_project("full")`.

## Summary

Totals over the five scenarios (five simulated days):

| Controller | Cooling energy kWh | Cooling kg CO₂ | Total kg CO₂ | Minutes outside limits | Chiller starts |
|---|---|---|---|---|---|
| Thermostatic baseline | 2642 | 1797 | 12070 | 0 | 212 |
| PI, no forecast | 2129 (−19 %) | 1448 | 11731 (−2.8 %) | 0 | 73 |
| MPC, no forecast | 1760 (−33 %) | 1197 | 11485 (−4.8 %) | 0 | 49 |
| MPC, forecast with errors | 1760 (−33 %) | 1197 | 11485 (−4.8 %) | 0 | 48 |
| MPC, perfect forecast | 1760 (−33 %) | 1197 | 11485 (−4.8 %) | 0 | 49 |

![Cooling energy](results/comparison_energy.png)

## What the results say

1. **The MPC uses a third less cooling energy than the thermostat** and 17 % less
   than PI, with all temperatures inside their limits.
2. **Total carbon falls much less, 4.8 %**, because the servers use most of the
   electricity and no cooling controller changes their useful load.
3. **The forecast adds nothing here.** Without forecast, with an imperfect one and
   with a perfect one the MPC saves the same. The gain comes from using a model of
   the plant, not from looking ahead. A likely reason is that the 2 m³ buffer
   stores too little cold for pre-cooling to matter; this has not been tested.
4. **About 19 of the 33 points also come from plain continuous control** (PI), so
   replacing on/off switching is the first thing worth doing.

## Temperature regulation

| Scenario | Baseline max server °C | PI | MPC (forecast) |
|---|---|---|---|
| S1 nominal | 70.2 | 70.8 | 71.9 |
| S2 peak load | 73.9 | 74.5 | 74.6 |
| S3 heat wave | 69.8 | 70.8 | 71.9 |
| S4 load spike | 73.7 | 74.6 | 74.5 |
| S5 worst case | 73.6 | 74.6 | 74.6 |

The limit is 75 °C. The better controllers run the servers warmer on purpose, so
they keep less margin than the baseline.

![MPC, worst case](results/mpc_forecast_worst_case.png)

## Performance envelope

Largest number of servers, as a factor of the design (200), that stays inside all
limits for a whole day. Cooling equipment and controller settings are unchanged.
The MPC is told the number of servers. Resolution of the search: 0.025.

| Controller | S2 peak load | S5 worst case |
|---|---|---|
| Thermostatic baseline | 1.11 | 1.08 |
| PI | 1.56 | 1.30 |
| MPC, no forecast | 1.56 | 1.30 |
| MPC, forecast | 1.56 | 1.30 |

The baseline gives up early because its fixed setpoints do not react to hotter
servers. PI and MPC reach the same size, which suggests that the cooling
equipment sets that limit, not the controller.

## Carbon footprint

Grid factor 0.680 kg CO₂ per kWh (Indonesia). If every day were the nominal day
S1, the MPC would avoid about **38 t CO₂ per year** compared with the thermostat
and about 16 t compared with PI, for a system with 144 kW of peak server power.
This only illustrates the size; real years do not repeat one day.

## Sensitivity: when the assumptions are wrong

One plant parameter is changed at a time. No controller is retuned, and the MPC
keeps its original model. Scenarios S1 and S5 together.

| Change in the plant | Baseline: kWh / min outside | PI | MPC |
|---|---|---|---|
| none | 1122 / 0 | 915 / 0 | 766 / 0 |
| chiller efficiency −33 % | 1523 / 0 | 1222 / 0 | 1066 / 0 |
| chiller efficiency +33 % | 921 / 0 | 761 / 0 | 616 / 0 |
| dry cooler 30 % smaller | 1216 / 0 | 1043 / 0 | 859 / **417** |
| dry cooler 30 % larger | 1059 / 0 | 827 / 0 | 717 / 0 |
| server thermal resistance −10 % | 1123 / 0 | 912 / 0 | 733 / 1 |
| server thermal resistance +10 % | 1123 / **685** | 1075 / 0 | 830 / **1215** |

- **PI is the only controller that stayed within limits in every case.**
- **The MPC breaks the limits when its model is wrong in the unsafe direction**
  (worst case 76.9 °C). It has no correction for model error. It should not be
  used on a real plant before this is added.
- The ranking by energy stays the same in all cases, but the size of the savings
  depends strongly on the assumed chiller efficiency.

## Trade-offs

| | Thermostat | PI | MPC |
|---|---|---|---|
| Energy | most | less | least |
| Copes with a wrong assumption | partly | yes | no |
| Needs | one temperature | two temperatures | a plant model, four measurements, an optimiser |
| Effort to set up | low | low | high |

## Limits of this evaluation

- The MPC model was fitted to the same simulated plant that it controls.
- MPC settings were chosen by hand, baseline and PI settings were searched.
- Four MPC design problems were found on these scenarios and fixed on them, so
  the scenarios are not an untouched test set.
- Equipment data is partly assumed, the servers are lumped into one mass, and
  chiller start costs are not modelled.
