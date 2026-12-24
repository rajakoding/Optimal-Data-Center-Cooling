# Plant Model

`Simulink/dataCenterPlant.slx`, built by `MATLAB/buildPlantModel.m`, with
parameters from `MATLAB/plantParameters.m`.

![Plant model](../Images/plant_model.png)

## Structure

```
PumpStation -> ServerRack -> DryCooler -> TrimChiller -> BufferTank -> PumpStation
```

| Part | What it models |
|---|---|
| ServerRack | Server power from utilization **and temperature**, one thermal mass, one thermal resistance to the cold plate pipe |
| PumpStation | Speed-controlled centrifugal pump (Simscape Fluids) with torque measurement |
| DryCooler | Coil pipe with a fan-speed-dependent conductance to outdoor air |
| TrimChiller | Cooling removed from an evaporator pipe, 20 % minimum load, 120 s lag, power from 0.52 of the Carnot COP with a temperature lift of at least 20 K (see [literature.md](literature.md)) |
| BufferTank | 2 m³ of water, the thermal storage a predictive controller can use |

Inputs: utilization, outdoor temperature, pump, fan and chiller commands.
Outputs: temperatures, mass flow, power of each consumer, heat rejected.

## Checks

`tests/testPlantModel.m` (5 tests):
- At steady state the rejected heat equals server heat plus part of the pump power.
- More load gives hotter servers and more IT power.
- More chiller command lowers the supply temperature and uses more power.
- More fan speed in cool air lowers the supply temperature.
- A slower pump gives less flow and a larger temperature rise.

These are sanity checks. The model is **not validated against measured data**.

## Open-loop results

Pump and fan at full speed, chiller fixed at half capacity.
`MATLAB/runOpenLoop.m` produces `results/openloop_metrics.csv`.

![Worst case](results/openloop_worst_case.png)

Without a controller every scenario leaves the limits for part of the day:
the supply is too cold at night in the milder cases, and in the worst case the
server reaches 78.8 °C and the supply 34.5 °C.

## Limitations

- All servers are one lumped thermal mass with the same utilization. Placement
  of critical loads cannot be studied with this model.
- The dry cooler has no air side: its conductance does not depend on air flow
  except through the fan command, and outdoor humidity is ignored.
- The chiller has a minimum load but no compressor cycle, minimum run time or
  start-up cost. Its efficiency follows one fraction of the Carnot COP at every
  operating point, not a manufacturer performance map.
- Condensation is represented only by the 25 °C lower supply limit.
- Most equipment sizes are assumptions (tagged [A] in `plantParameters.m`).
