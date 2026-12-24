function metrics = runOpenLoop()
%RUNOPENLOOP Run all scenarios with fixed commands (no controller).
%   METRICS = RUNOPENLOOP() simulates the five scenarios with the pump and fan
%   at full speed and the chiller fixed at half capacity. It saves the metrics
%   to docs/results/openloop_metrics.csv and a plot of the worst case to
%   docs/results/openloop_worst_case.png.

root = fileparts(fileparts(mfilename('fullpath')));
resultsFolder = fullfile(root, 'docs', 'results');
plant = plantParameters();
commands = struct('pump', 1, 'fan', 1, 'chiller', 0.5);
scenarios = ["s1_nominal", "s2_peak_load", "s3_heat_wave", "s4_load_spike", "s5_worst_case"];

rows = cell(numel(scenarios), 1);
for k = 1:numel(scenarios)
    profile = readtable(fullfile(root, 'data', 'sample', scenarios(k) + ".csv"));
    results = simulatePlant(profile, commands, plant);
    assert(all(isfinite(results{:, :}), 'all'), 'Non-finite result in %s.', scenarios(k));
    rows{k} = [table(scenarios(k), 'VariableNames', {'scenario'}), computeMetrics(results, plant)];
end
metrics = vertcat(rows{:});
writetable(metrics, fullfile(resultsFolder, 'openloop_metrics.csv'));
plotResults(results, plant, fullfile(resultsFolder, 'openloop_worst_case.png'));
disp(metrics);
end

function plotResults(results, plant, fileName)
%PLOTRESULTS Temperatures and power for one scenario, with the limits.
hour = results.time_s / 3600;
figureHandle = figure('Visible', 'off', 'Position', [100 100 900 650]);
if exist('theme', 'file')
    theme(figureHandle, 'light');   % readable in the README in any MATLAB theme
end
layout = tiledlayout(figureHandle, 3, 1);
title(layout, 'Open loop, worst case scenario (S5)');

nexttile(layout);
plot(hour, results.T_server, 'LineWidth', 1.2);
yline(plant.server.maxTemp, '--', 'limit');
ylabel('Server (\circC)');

nexttile(layout);
plot(hour, results.T_supply, hour, results.ambient_degC, 'LineWidth', 1.2);
yline(plant.coolant.maxSupplyTemp, '--', 'max supply');
yline(plant.coolant.minSupplyTemp, '--', 'min supply');
ylabel('\circC');
legend('Coolant supply', 'Outdoor air', 'Location', 'northwest');

nexttile(layout);
plot(hour, results.P_IT/1000, hour, results.P_chiller/1000, 'LineWidth', 1.2);
ylabel('kW');
xlabel('Time (h)');
legend('IT power', 'Chiller power', 'Location', 'northwest');

exportgraphics(figureHandle, fileName, 'Resolution', 130);
close(figureHandle);
end
