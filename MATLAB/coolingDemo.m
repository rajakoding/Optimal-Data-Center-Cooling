%[text] # Optimal Data Center Cooling: demo
%[text] Three controllers cool the same simulated server room on the same hot, busy afternoon, and a fault detector watches the equipment. Run the sections in order from the root folder of the repository. The whole demo takes a few minutes, most of it in the predictive controller.
%[text] All load and weather data are synthetic and every result is from simulation.
%[text:tableOfContents]{"heading":"Contents"}
if ~exist("loadScenarios", "file")
    addpath(fullfile(pwd, "MATLAB"));
end
plant = plantParameters();
%%
%[text] ## The afternoon to be cooled
%[text] We take 10:00 to 16:00 of scenario S5: a heat wave, with every server at full load from 13:00. The predictive controller is only told about the planned load of scenario S2, so the spike is a surprise to it.
[profiles, names] = loadScenarios();
window = 601:961;
day = profiles{5}(window, :);
planned = profiles{2}(window, :);
hour = day.time_s / 3600;
yyaxis left
plot(hour, 100*day.utilization)
ylabel("Server utilization (%)")
yyaxis right
plot(hour, day.ambient_degC)
ylabel("Outdoor temperature (degC)")
xlabel("Time of day (h)")
title("Load and weather")
grid on
%%
%[text] ## Run the three controllers
%[text] The thermostat switches the fan and chiller on and off. The PI controller modulates them. The model predictive controller (MPC) plans one hour ahead every five minutes. All start from the same state. The first hour is left to settle and is not counted in the numbers.
controllers = ["baseline", "pi", "mpc_forecast"];
labels = ["Thermostat", "PI", "MPC"];
runs = cell(1, 3);
energy_kWh = zeros(3, 1);
minutesOutside = zeros(3, 1);
settled = day.time_s >= day.time_s(1) + 3600;
for k = 1:3
    results = runController(controllers(k), {day}, {planned}, plant);
    runs{k} = results{1};
    metrics = computeMetrics(runs{k}(settled, :), plant);
    energy_kWh(k) = metrics.coolingEnergy_kWh;
    minutesOutside(k) = metrics.timeOutside_min;
end
table(labels', energy_kWh, minutesOutside, VariableNames=["controller", "coolingEnergy_kWh", "minutesOutsideLimits"])
%%
%[text] ## Server temperature
%[text] The limit is 75 degC. Running close to it saves chiller electricity, but the servers then use slightly more because of leakage.
hold on
for k = 1:3
    plot(hour, runs{k}.T_server, DisplayName=labels(k))
end
yline(plant.server.maxTemp, "--", "limit", HandleVisibility="off")
hold off
xlabel("Time of day (h)")
ylabel("Server temperature (degC)")
legend(Location="southoutside", Orientation="horizontal")
grid on
%%
%[text] ## Electricity used for cooling
%[text] Chiller, dry cooler fan and pump together.
hold on
for k = 1:3
    power = (runs{k}.P_chiller + runs{k}.P_fan + runs{k}.P_pump) / 1000;
    plot(hour, power, DisplayName=labels(k))
end
hold off
xlabel("Time of day (h)")
ylabel("Cooling power (kW)")
legend(Location="southoutside", Orientation="horizontal")
grid on
%%
%[text] ## A fault that the controller hides
%[text] Now the dry cooler loses 30 % of its conductance, as if it were fouled. The PI controller compensates, so a temperature alarm stays quiet. The detector compares each component with its healthy behaviour instead. See `docs/fault-detection.md`.
healthy = simulatePI({day});
detector = calibrateFaultDetector(healthy);
fouled = plant;
fouled.dryCooler.nominalUA = 0.7*plant.dryCooler.nominalUA;
faulty = simulatePI({day}, piParameters(), fouled);
[alarmTime_h, deviation, components] = detectFaults(faulty{1}, detector);
plot(hour, 100*deviation)
xlabel("Time of day (h)")
ylabel("Deviation from healthy (%)")
legend(components, Location="southoutside", Orientation="horizontal")
grid on
%%
%[text] The alarm and the temperature limits for the faulty run:
table(components', alarmTime_h', VariableNames=["component", "hoursUntilAlarm"])
faultyMetrics = computeMetrics(faulty{1}(settled, :), plant);
minutesOutsideLimits = faultyMetrics.timeOutside_min
%%
%[text] ## Where to go next
%[text] - `run_project` checks the installation, `run_project("full")` reproduces every result
%[text] - `docs/evaluation.md` compares the controllers over five whole days
%[text] - `Simulink/mpcControl.slx` shows the predictive controller \

%[appendix]{"version":"1.0"}
%---
%[metadata:view]
%   data: {"layout":"inline"}
%---
