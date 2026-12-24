# Requirements and Status

What the competition and the project brief ask for, and where this repository
meets it. Collected from the MathWorks pages on 24 December 2026; check them
again before submitting.

## Two different programs

| | Global Student Challenge 2026 (competition) | Challenge Project Hub (#196) |
|---|---|---|
| Register and submit | Forms on the [competition page](https://www.mathworks.com/academia/students/competitions/student-challenge/global-student-challenge.html) | Forms on the [project page](https://github.com/mathworks/MATLAB-Simulink-Challenge-Project-Hub/tree/main/projects/Optimal%20Data%20Center%20Cooling) |
| Deadline | **5 March 2027** (registration and submission) | 4 months after registration, extension on request |
| Video required | Yes | No |
| Prizes | $2,000 first, $1,500 second, $500 regional, and certificates | Certificate, recommendation, T-shirt, some $200 |

The competition page says that the project page forms are **not** part of the
competition. Ask MathWorks before entering both.

## Competition rules

- [ ] All members are enrolled students (bachelor, master or PhD) and at least 18
- [ ] One representative registers, submits, receives and shares any prize
- [ ] Category: Sustainability and Renewable Energy (#196 is listed there)
- [ ] Public GitHub repository
- [x] Code and documentation in English
- [x] README with title, problem statement, approach, use of MATLAB and Simulink, use of generative AI, structure, main results
- [ ] Video of 3 to 5 minutes (over 6 minutes is not judged): introduction, Simulink demo, generative AI demo. Script in [video-script.md](video-script.md)
- [ ] `#GlobalStudentChallenge2026` in the video title, on YouTube, with captions if not in English
- [ ] Original work of the team that does not infringe the rights of others
- After submission the entry cannot be changed until judging ends
- MathWorks receives a royalty-free licence to use the entry; the team keeps the copyright

## Judging rubric (100 points)

| Criterion | Points | Where to look in this repository |
|---|---|---|
| Depth of solution | 20 | Plant, three controllers, evaluation, sensitivity, fault detection |
| Use of generative AI | 20 | [genai-log.md](genai-log.md). The team still has to review it |
| Real-world relevance | 15 | Sourced parameters in [literature.md](literature.md) |
| Novelty | 15 | [Fault detection](fault-detection.md) while a controller hides the fault. Still a likely weak point, see [next-steps.md](next-steps.md) |
| Code, model and documentation quality | 15 | Entry point, tests, documents |
| Video | 15 | Not made yet |

Ties are broken in this order: depth, relevance, novelty.

## Technical requirements from the project brief

The "evidence" column is our reading, not an official rule.

| ID | Requirement | Evidence in this repository | Status |
|---|---|---|---|
| R1 | Plant and controller with Simscape Fluids, MATLAB, Simulink | `Simulink/*.slx` | Met |
| R2 | Enough detail to capture the important dynamics | [model.md](model.md) | Met, not validated against measurements |
| R3 | Dynamic loads: outdoor weather **and** server load | `data/sample/` | Met, synthetic profiles |
| R4 | Heat that depends on load **and** temperature | Leakage term in the server model | Met |
| R5 | Works across operating conditions | [scenarios.md](scenarios.md) | Met |
| R6 | Thermostatic controller as baseline | [baseline.md](baseline.md) | Met |
| R7 | Predictive or intelligent controller | MPC, [controllers.md](controllers.md) | Met |
| R8 | Temperature kept in the wanted range | [evaluation.md](evaluation.md) | Met in the scenarios tested |
| R9 | Does the performance envelope grow | [evaluation.md](evaluation.md) | Answered |
| R10 | Difference in carbon footprint | [evaluation.md](evaluation.md) | Answered |

Optional extensions named by the brief:

- Predicting component failures: **partly**. Faults are detected and located in
  simulation ([fault-detection.md](fault-detection.md)); the time of a failure is
  not predicted.
- Optimal placement of critical loads: not done.

## Repository requirements (Project Hub guide, also good for the competition)

- [x] MIT or BSD 2-Clause licence
- [x] README with description, setup, how to run, results and dependencies
- [x] One entry point that runs everything without editing code (`MATLAB/run_project.m`)
- [x] Small sample data in `data/sample/`
- [x] No trained machine learning model is used, so none has to be shipped
- [x] List of required toolboxes
- [x] Quick demo with the expected output
- [x] Relative paths, no large files, `.gitignore`
- [ ] Meaningful commits
- [ ] Checked from a real clone

## Rules for using generative AI

- Understand and be able to explain every line and block
- Test all AI output and check it against the MathWorks documentation
- Name the AI tools and what they did
- Keep the prompts or chat logs
- Never invent data, results or citations
