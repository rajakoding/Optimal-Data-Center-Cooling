function plotOverview()
%PLOTOVERVIEW Summary figures of the scenarios and the main results.
%   PLOTOVERVIEW() saves two figures to docs/results:
%     scenarios.png - server load and outdoor temperature of the five days
%     overview.png  - energy, carbon, chiller starts and largest IT load of
%                     the thermostat, PI and MPC
%   It reads data/sample and the result files written by compareControllers
%   and performanceEnvelope; it simulates nothing.

root = fileparts(fileparts(mfilename('fullpath')));
addpath(fullfile(root, 'MATLAB'));
resultsFolder = fullfile(root, 'docs', 'results');
plotScenarioDays(fullfile(resultsFolder, 'scenarios.png'));
plotHeadlines(resultsFolder, fullfile(resultsFolder, 'overview.png'));
end

function plotScenarioDays(fileName)
%PLOTSCENARIODAYS Load and outdoor temperature of every scenario.
[profiles, names] = loadScenarios();
titles = ["S1 nominal", "S2 peak load", "S3 heat wave", "S4 load spike", "S5 worst case"];

figureHandle = newFigure([1100 460]);
layout = tiledlayout(figureHandle, 2, numel(names), 'TileSpacing', 'compact', ...
    'Padding', 'compact');
title(layout, 'The five test days');
xlabel(layout, 'Time of day (h)');
for k = 1:numel(names)
    profile = profiles{k};
    hour = profile.time_s / 3600;

    nexttile(layout, k);
    area(hour, 100*profile.utilization, 'FaceAlpha', 0.35, 'LineWidth', 1.2);
    title(titles(k), 'FontWeight', 'normal');
    ylim([0 105]); xlim([0 24]); xticks(0:6:24); grid on
    if k == 1
        ylabel('Server load (%)');
    end

    nexttile(layout, numel(names) + k);
    plot(hour, profile.ambient_degC, 'LineWidth', 1.6, 'Color', [0.85 0.33 0.10]);
    ylim([22 37]); xlim([0 24]); xticks(0:6:24); grid on
    if k == 1
        ylabel('Outdoor air (\circC)');
    end
end
exportgraphics(figureHandle, fileName, 'Resolution', 130);
close(figureHandle);
end

function plotHeadlines(resultsFolder, fileName)
%PLOTHEADLINES Four bar charts that compare the three controllers.
names = ["baseline", "pi", "mpc_forecast"];
labels = categorical(["Thermostat", "PI", "MPC"], ["Thermostat", "PI", "MPC"]);
colors = [0.55 0.55 0.58; 0.00 0.45 0.74; 0.47 0.67 0.19];

comparison = readtable(fullfile(resultsFolder, 'comparison.csv'), 'TextType', 'string');
[~, row] = ismember(names, comparison.controller);

capacity = zeros(numel(names), 1);
for k = 1:numel(names)
    envelope = readtable(fullfile(resultsFolder, "envelope_" + names(k) + ".csv"), ...
        'TextType', 'string');
    capacity(k) = envelope.maxITPeak_kW(envelope.scenario == "s2_peak_load");
end

panels = {
    comparison.coolingEnergy_kWh(row), 'Cooling energy (kWh, 5 days)', 'lower is better', '%.0f'
    comparison.totalCO2_kg(row)/1000, 'Total carbon (t CO_2, 5 days)', 'lower is better', '%.2f'
    comparison.chillerStarts(row), 'Chiller starts (5 days)', 'lower is better', '%.0f'
    capacity, 'Largest IT load on S2 (kW)', 'higher is better', '%.0f'};

figureHandle = newFigure([1100 340]);
layout = tiledlayout(figureHandle, 1, 4, 'TileSpacing', 'compact', 'Padding', 'compact');
title(layout, 'Thermostat, PI and MPC at a glance');
for k = 1:size(panels, 1)
    [values, heading, direction, format] = panels{k, :};
    nexttile(layout);
    bars = bar(labels, values, 'FaceColor', 'flat');
    bars.CData = colors;
    text(1:numel(values), values, compose(format, values), ...
        'HorizontalAlignment', 'center', 'VerticalAlignment', 'bottom');
    title(heading, direction, 'FontWeight', 'normal');
    ylim([0 1.15*max(values)]);
    grid on
end
exportgraphics(figureHandle, fileName, 'Resolution', 130);
close(figureHandle);
end

function figureHandle = newFigure(sizeInPixels)
%NEWFIGURE Hidden figure with a light background, readable in any theme.
figureHandle = figure('Visible', 'off', 'Position', [100 100 sizeInPixels]);
if exist('theme', 'file')
    theme(figureHandle, 'light');
end
end
