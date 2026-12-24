# Video Script (draft)

Target length: 4 minutes. The limit is 3 to 5 minutes, and a video over 6
minutes is not judged. Title must contain `#GlobalStudentChallenge2026`.
Upload to YouTube. Read the narration in your own words.

| Time | On screen | Narration |
|---|---|---|
| 0:00 – 0:25 | Title slide, team names | "Data centers turn electricity into heat, and removing that heat costs more electricity. We asked how much of it a better controller can save without letting the servers overheat." |
| 0:25 – 1:00 | Diagram: servers, pump, dry cooler, chiller | "We modelled a 144 kilowatt liquid-cooled server room in Jakarta. Water carries the heat from the servers to a dry cooler with a fan. A chiller takes over when the outdoor air is too warm. Servers must stay below 75 degrees, and the water between 25 and 32." |
| 1:00 – 1:40 | Open `dataCenterPlant.slx`, zoom into the server model and the loop | "The plant is built with Simscape Fluids. Server power depends on load and also on temperature, because hot chips leak more. So running warmer saves chiller energy but costs some server energy." |
| 1:40 – 2:20 | Open `mpcControl.slx`; show `mpcCost.m` | "We compare a thermostat, a PI controller, and model predictive control. Every five minutes the MPC plans one hour ahead and picks the cheapest fan and chiller commands that keep the limits. It also corrects its own model from what it measures." |
| 2:20 – 3:05 | Result table, `comparison_energy.png`, `comparison_temperatures.png`, then `fault_detection.png` | "Over five test days the thermostat used 1878 kilowatt hours for cooling. PI used 28 percent less and MPC 35 percent less, with every limit held. With the same equipment, MPC can also carry about 40 percent more IT load than the thermostat on a normal peak day. Total carbon falls only about 4 percent, because the servers use most of the power. A good controller also hides faults, so we added a detector that notices a fouled dry cooler or a worn pump while temperatures still look normal." |
| 3:05 – 3:35 | Screen capture of Claude Code building or testing a model through the MATLAB MCP Server | "We used Claude Code with the MATLAB MCP Server. It wrote most of the code and ran it in MATLAB. It also got things wrong. Our first MPC broke the temperature limit when the model was slightly off, and our chiller efficiency was below the legal minimum. We found both by testing and checking sources, and fixed them." |
| 3:35 – 4:00 | Limits slide, repository link | "These are simulations with synthetic load, not measurements. The next step is to validate against real data. All code is on GitHub." |

## Before recording

- [ ] Run `run_project` once so that the models and figures are ready
- [ ] Use `MATLAB/coolingDemo.m` for the screen capture of the runs
- [ ] Every speaker can answer the questions in the team's review
- [ ] Capture the generative AI part from a real session, not a re-enactment
- [ ] Add captions if the narration is not in English
