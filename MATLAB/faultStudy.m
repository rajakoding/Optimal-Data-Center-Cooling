function [summary, detector] = faultStudy()
%FAULTSTUDY Can component faults be seen while the controller hides them?
%   [SUMMARY, DETECTOR] = FAULTSTUDY() simulates the PI controller with healthy
%   equipment and with four kinds of fault at two sizes, on all five
%   scenarios, and applies detectFaults to noisy measurements. The detector is
%   calibrated on healthy runs of S1 and S2 only; healthy S3, S4 and S5 show
%   the false alarms. Faults are present from the start of the day. Results are
%   saved to docs/results/fault_detection.csv and .png. It takes a few minutes.

root = fileparts(fileparts(mfilename('fullpath')));
folder = fullfile(root, 'docs', 'results');
profiles = loadScenarios();
design = plantParameters();

% name, component that should raise the alarm, equipment, parameter, factor
cases = {
    "healthy",                        "",          "",          "",                  1
    "dry cooler UA -15 %",            "dryCooler", "dryCooler", "nominalUA",         0.85
    "dry cooler UA -30 %",            "dryCooler", "dryCooler", "nominalUA",         0.70
    "pump speed -8 %",                "pump",      "pump",      "maxSpeed",          0.92
    "pump speed -15 %",               "pump",      "pump",      "maxSpeed",          0.85
    "chiller efficiency -10 %",       "chiller",   "chiller",   "carnotFraction",    0.90
    "chiller efficiency -20 %",       "chiller",   "chiller",   "carnotFraction",    0.80
    "server contact resistance +8 %", "server",    "server",    "thermalResistance", 1.08
    "server contact resistance +15 %","server",    "server",    "thermalResistance", 1.15};

% Healthy runs first: two calibrate the detector
healthy = simulatePI(profiles, piParameters(), design);
noisy = cellfun(@(r, k) addNoise(r, k), healthy, reshape(num2cell(1:numel(healthy)), size(healthy)), ...
    'UniformOutput', false);
detector = calibrateFaultDetector(noisy(1:2), design);

summary = table();
example = [];
for c = 1:size(cases, 1)
    plant = design;
    if cases{c, 3} ~= ""
        plant.(cases{c, 3}).(cases{c, 4}) = plant.(cases{c, 3}).(cases{c, 4}) * cases{c, 5};
        [runs, metrics] = simulatePI(profiles, piParameters(), plant);
        data = cellfun(@(r, k) addNoise(r, 100*c + k), runs, reshape(num2cell(1:numel(runs)), size(runs)), ...
            'UniformOutput', false);
        scenarios = 1:numel(profiles);
    else
        [~, metrics] = simulatePI(profiles, piParameters(), design);
        data = noisy;
        scenarios = 3:numel(profiles);   % not used for calibration
    end

    detected = 0;
    wrong = 0;
    delays = [];
    for s = scenarios
        [alarmTime, deviation, names] = detectFaults(data{s}, detector, design);
        alarmed = names(~isnan(alarmTime));
        if cases{c, 2} == ""
            wrong = wrong + ~isempty(alarmed);
            continue
        end
        hit = names == cases{c, 2};
        if ~isnan(alarmTime(hit))
            detected = detected + 1;
            delays(end + 1) = alarmTime(hit); %#ok<AGROW>
        end
        wrong = wrong + any(alarmed ~= cases{c, 2});
        if c == 3 && s == 1
            example = struct('time_h', data{s}.time_s/3600, 'deviation', deviation, ...
                'names', names, 'threshold', detector.threshold);
        end
    end
    medianDelay = NaN;
    if ~isempty(delays)
        medianDelay = median(delays);
    end
    summary = [summary; table(cases{c, 1}, numel(scenarios), detected, wrong, ...
        medianDelay, sum(metrics.timeOutside_min), 'VariableNames', {'case', 'runs', ...
        'detected', 'runsWithOtherAlarm', 'medianAlarmTime_h', 'minutesOutsideLimits'})]; %#ok<AGROW>
    fprintf('%s done\n', cases{c, 1});
end

writetable(summary, fullfile(folder, 'fault_detection.csv'));
plotExample(example, fullfile(folder, 'fault_detection.png'));
disp(summary);
end

function results = addNoise(results, seed)
%ADDNOISE Sensor noise: 0.1 K on water and server, 0.2 K on air, 1 % on the rest.
stream = RandStream('mt19937ar', 'Seed', seed);
n = height(results);
for name = ["T_server", "T_supply", "T_return"]
    results.(name) = results.(name) + 0.1 * randn(stream, n, 1);
end
results.ambient_degC = results.ambient_degC + 0.2 * randn(stream, n, 1);
for name = ["mdot", "P_IT", "P_chiller", "Q_dry", "Q_chiller"]
    results.(name) = results.(name) .* (1 + 0.01 * randn(stream, n, 1));
end
end

function plotExample(example, file)
%PLOTEXAMPLE Deviation of each component for one faulty day.
figureHandle = figure('Visible', 'off', 'Position', [100 100 900 420]);
if exist('theme', 'file')
    theme(figureHandle, 'light');
end
plot(example.time_h, 100 * example.deviation, 'LineWidth', 1.2);
hold on;
yline(-100 * example.threshold(2), '--', 'dry cooler alarm threshold');
xlabel('Time (h)');
ylabel('Deviation from healthy (%)');
title('Dry cooler with 30 % less conductance, nominal day, PI control');
legend(["Pump", "Dry cooler", "Chiller", "Server path"], ...
    'Location', 'southoutside', 'Orientation', 'horizontal');
grid on;
exportgraphics(figureHandle, file, 'Resolution', 130);
close(figureHandle);
end
