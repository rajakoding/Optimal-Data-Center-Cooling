function plotControlResults(results, plant, plotTitle, fileName)
%PLOTCONTROLRESULTS Temperatures, commands and power of one closed-loop run.
%   PLOTCONTROLRESULTS(RESULTS, PLANT, PLOTTITLE, FILENAME) saves a figure.

hour = results.time_s / 3600;
figureHandle = figure('Visible', 'off', 'Position', [100 100 900 800]);
if exist('theme', 'file')
    theme(figureHandle, 'light');   % readable in the README in any MATLAB theme
end
layout = tiledlayout(figureHandle, 4, 1);
title(layout, plotTitle);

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
stairs(hour, [results.fanCommand, results.chillerCommand], 'LineWidth', 1);
ylim([-0.05 1.1]);
ylabel('Command');
legend('Fan', 'Chiller', 'Location', 'northwest');

nexttile(layout);
plot(hour, (results.P_chiller + results.P_fan + results.P_pump)/1000, 'LineWidth', 1);
ylabel('Cooling (kW)');
xlabel('Time (h)');

exportgraphics(figureHandle, fileName, 'Resolution', 130);
close(figureHandle);
end
