# Open Work and Ideas for the Team

What works today: the plant, a thermostat, a PI controller and a predictive
controller with three kinds of forecast, their comparison, and a detector for
component faults. These are the places where it can become better. None is done
yet.

## Strengthen what we claim

| Task | Why | Suggested area |
|---|---|---|
| Find sources for chiller, dry cooler and pump data | Many sizes are team assumptions, tagged `[A]` in `MATLAB/plantParameters.m` | Data |
| Use measured load and weather data | All profiles are synthetic | Data |
| Check the Jakarta dew point and daily temperature swing | They set the lower supply limit and the weather profiles | Data |
| Test on new days not used during development | The five test days are also the days the controllers were developed on | Control |
| Read the three remaining references of the project brief | See `literature.md` | Research |

## Improve the controllers

| Idea | Why | Suggested area |
|---|---|---|
| Tune the MPC by a recorded search | Baseline and PI were searched, the MPC settings were chosen by hand | Control |
| Control the pump speed too | All controllers run it at full speed | Control |
| Smooth the on/off behaviour at low chiller load | The chiller cannot run below 20 % | Control |

## Improve the fault detector

| Idea | Why |
|---|---|
| Add sensor bias and drift to the test | Only random noise is tested; real sensors are worse |
| Let a fault grow over days and estimate when it will reach a limit | This would be failure *prediction*, the full item of the project brief |
| Let the controller react to an alarm, for example by lowering the allowed server load | Turns detection into an action |
| Run the detector with the MPC as well | It was tested with the PI controller only |
| Check false alarms on more healthy days | Only three healthy runs are checked now |
| Calibrate on another day in `coolingDemo.m` | The demo calibrates and tests the detector on the same day |

## Other new features

| Idea | Why |
|---|---|
| Make the forecast worth something: larger thermal storage, or grid carbon intensity that changes by the hour | With the present plant, a perfect forecast saves almost nothing over no forecast |
| Humidity and water use of an evaporative cooling stage | Common in real data centres, relevant for Jakarta |
| Placement of critical loads | Optional item in the project brief |
| A small app to choose a scenario and controller and watch the run | Helps the video |

## Before you change something

1. Run `runtests('tests')` in the project folder.
2. Change the code or parameters. Models are built by the `build...Model.m`
   scripts, so edit the script, not the `.slx` file: git cannot merge `.slx`.
3. Rerun the tests and `run_project` and compare with the stored
   results in `docs/results/`.
4. Add a row to `genai-log.md` if you used an AI tool.
