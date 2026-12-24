function summary = compareControllers(controllers)
%COMPARECONTROLLERS Run the controllers on all scenarios and compare them.
%   SUMMARY = COMPARECONTROLLERS() runs the thermostatic baseline, the PI
%   controller and the MPC with no forecast, a forecast with errors, and a
%   perfect forecast. It takes about half an hour.
%
%   SUMMARY = COMPARECONTROLLERS(CONTROLLERS) runs only the named ones.
%
%   Each run saves docs/results/<name>_metrics.csv and a plot of scenario S5.
%   When all metrics files exist, docs/results/comparison.csv is written with
%   totals over the five scenarios.

arguments
    controllers (1,:) string = ["baseline", "pi", "mpc_no_forecast", "mpc_forecast", "mpc_perfect"]
end

root = fileparts(fileparts(mfilename('fullpath')));
folder = fullfile(root, 'docs', 'results');
[profiles, scenarios] = loadScenarios();
planned = profiles([1 2 3 1 2]);   % S4 and S5 have load that nobody planned
plant = plantParameters();

for name = controllers
    switch name
        case "baseline"
            [results, metrics] = simulateBaseline(profiles, baselineParameters(), plant);
            label = "Thermostatic baseline";
        case "pi"
            [results, metrics] = simulatePI(profiles, piParameters(), plant);
            label = "PI without forecast";
        case "mpc_no_forecast"
            [results, metrics] = simulateMPC(profiles, planned, "none");
            label = "MPC without forecast";
        case "mpc_forecast"
            [results, metrics] = simulateMPC(profiles, planned, "forecast");
            label = "MPC with forecast";
        case "mpc_perfect"
            [results, metrics] = simulateMPC(profiles, planned, "perfect");
            label = "MPC with perfect forecast";
        otherwise
            error('compareControllers:unknown', 'Unknown controller "%s".', name);
    end
    metrics = [table(scenarios', 'VariableNames', {'scenario'}), metrics]; %#ok<AGROW>
    writetable(metrics, fullfile(folder, name + "_metrics.csv"));
    plotControlResults(results{end}, plant, label + ", worst case scenario (S5)", ...
        fullfile(folder, name + "_worst_case.png"));
    fprintf('%s done\n', name);
end

summary = summarise(folder);
end

function summary = summarise(folder)
%SUMMARISE Totals over the scenarios for every controller that has been run.
names = ["baseline", "pi", "mpc_no_forecast", "mpc_forecast", "mpc_perfect"];
files = fullfile(folder, names + "_metrics.csv");
summary = table();
if ~all(isfile(files))
    return
end
for k = 1:numel(names)
    m = readtable(files(k));
    summary = [summary; table(names(k), sum(m.coolingEnergy_kWh), sum(m.coolingCO2_kg), ...
        sum(m.totalCO2_kg), sum(m.timeOutside_min), max(m.maxServerTemp_degC), ...
        sum(m.chillerStarts), 'VariableNames', {'controller', 'coolingEnergy_kWh', ...
        'coolingCO2_kg', 'totalCO2_kg', 'timeOutside_min', 'maxServerTemp_degC', ...
        'chillerStarts'})]; %#ok<AGROW>
end
summary.coolingSavingVsBaseline_pct = 100*(1 - summary.coolingEnergy_kWh / summary.coolingEnergy_kWh(1));
summary.totalCO2SavingVsBaseline_pct = 100*(1 - summary.totalCO2_kg / summary.totalCO2_kg(1));
writetable(summary, fullfile(folder, 'comparison.csv'));
disp(summary);
end
