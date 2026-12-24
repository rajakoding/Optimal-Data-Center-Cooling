function plotComparison()
%PLOTCOMPARISON Cooling energy and cooling carbon of all controllers.
%   PLOTCOMPARISON() reads the metrics files written by compareControllers and
%   saves docs/results/comparison_energy.png.

root = fileparts(fileparts(mfilename('fullpath')));
folder = fullfile(root, 'docs', 'results');
names = ["baseline", "pi", "mpc_no_forecast", "mpc_forecast", "mpc_perfect"];
labels = ["Thermostat", "PI", "MPC, no forecast", "MPC, forecast", "MPC, perfect forecast"];
scenarios = ["S1 nominal", "S2 peak", "S3 heat wave", "S4 spike", "S5 worst"];

energy = zeros(numel(scenarios), numel(names));
for k = 1:numel(names)
    metrics = readtable(fullfile(folder, names(k) + "_metrics.csv"));
    energy(:, k) = metrics.coolingEnergy_kWh;
end

figureHandle = figure('Visible', 'off', 'Position', [100 100 900 420]);
if exist('theme', 'file')
    theme(figureHandle, 'light');
end
bar(categorical(scenarios, scenarios), energy);
ylabel('Cooling energy per day (kWh)');
title('Cooling energy by controller and scenario');
legend(labels, 'Location', 'northwest');
grid on;
exportgraphics(figureHandle, fullfile(folder, 'comparison_energy.png'), 'Resolution', 130);
close(figureHandle);
end
