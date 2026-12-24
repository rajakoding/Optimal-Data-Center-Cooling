# Open Work and Ideas for the Team

What works today is the plant, four kinds of controller and their comparison.
These are the places where it can become better. None is done yet.

## First priority: make the MPC safe when its model is wrong

With server thermal resistance 10 % above the model, the MPC spends 1215 of
2880 minutes outside the limits (PI: none); with a 30 % smaller dry cooler,
417 minutes. A usual fix is to estimate the difference between measured and
predicted temperatures and add it to the prediction (offset-free MPC). See
`evaluation.md`, then rerun `sensitivityAnalysis("mpc_forecast")`.

## Strengthen what we claim

| Task | Why | Suggested area |
|---|---|---|
| Find sources for chiller, dry cooler and pump data | Many sizes are team assumptions, tagged `[A]` in `MATLAB/plantParameters.m` | Data |
| Use measured load and weather data | All profiles are synthetic | Data |
| Check the Jakarta dew point and daily temperature swing | They set the lower supply limit and the weather profiles | Data |
| Read the three remaining references of the project brief | See `literature.md` | Research |

## Improve the controllers

| Idea | Why | Suggested area |
|---|---|---|
| Tune the MPC by a recorded search | Baseline and PI were searched, the MPC settings were chosen by hand | Control |
| Control the pump speed too | All controllers run it at full speed | Control |
| Smooth the on/off behaviour at low chiller load | The chiller cannot run below 20 % | Control |

## New features

| Idea | Why |
|---|---|
| Make the forecast worth something: larger thermal storage, or grid carbon intensity that changes by the hour | With the present plant, a perfect forecast saves almost nothing over no forecast |
| Humidity and water use of an evaporative cooling stage | Common in real data centres, relevant for Jakarta |
| Failure prediction for pump, fan or chiller | Optional item in the project brief |
| Placement of critical loads | Optional item in the project brief |
| A small app to choose a scenario and controller and watch the run | Helps the video |

## Before you change something

1. Run `runtests('tests')` in the project folder.
2. Change the code or parameters. Models are built by the `build...Model.m`
   scripts, so edit the script, not the `.slx` file: git cannot merge `.slx`.
3. Rerun the tests and `run_project` and compare with `results/`.
4. Add a row to `genai-log.md` if you used an AI tool.
