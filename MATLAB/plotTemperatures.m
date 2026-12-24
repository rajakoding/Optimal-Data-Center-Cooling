function plotTemperatures()
%PLOTTEMPERATURES The three controllers side by side on the worst case day.
%   PLOTTEMPERATURES() simulates the thermostat, the PI controller and the MPC
%   with forecast on scenario S5 and saves docs/results/comparison_temperatures.png.
%   The MPC run takes a few minutes.

root = fileparts(fileparts(mfilename('fullpath')));
plant = plantParameters();
profiles = loadScenarios();
controllers = ["baseline", "pi", "mpc_forecast"];
labels = ["Thermostat", "PI", "MPC with forecast"];

runs = cell(1, 3);
for k = 1:3
    results = runController(controllers(k), profiles(5), profiles(2), plant);
    runs{k} = results{1};
end

figureHandle = figure('Visible', 'off', 'Position', [100 100 900 760]);
if exist('theme', 'file')
    theme(figureHandle, 'light');
end
layout = tiledlayout(figureHandle, 3, 1, 'TileSpacing', 'compact');
title(layout, 'Worst case day (S5): heat wave and full load from 13:00');

ax = nexttile(layout);
drawSignal(ax, runs, @(r) r.T_server);
yline(ax, plant.server.maxTemp, '--k', 'limit', 'HandleVisibility', 'off');
ylabel(ax, 'Server (degC)');

ax = nexttile(layout);
drawSignal(ax, runs, @(r) r.T_supply);
yline(ax, [plant.coolant.minSupplyTemp plant.coolant.maxSupplyTemp], '--k', ...
    'HandleVisibility', 'off');
ylabel(ax, 'Coolant supply (degC)');

ax = nexttile(layout);
drawSignal(ax, runs, @(r) (r.P_chiller + r.P_fan + r.P_pump)/1000);
ylabel(ax, 'Cooling power (kW)');
xlabel(ax, 'Time of day (h)');
legend(ax, labels, 'Location', 'southoutside', 'Orientation', 'horizontal');

exportgraphics(figureHandle, fullfile(root, 'docs', 'results', ...
    'comparison_temperatures.png'), 'Resolution', 130);
close(figureHandle);
end

function drawSignal(ax, runs, signal)
%DRAWSIGNAL One line per controller.
hold(ax, 'on');
for k = 1:numel(runs)
    plot(ax, runs{k}.time_s/3600, signal(runs{k}), 'LineWidth', 1.1);
end
grid(ax, 'on');
xlim(ax, [0 24]);
end
