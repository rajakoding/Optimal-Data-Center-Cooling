function [best, history] = tuneBaseline()
%TUNEBASELINE Tune the thermostatic controller by coordinate search.
%   [BEST, HISTORY] = TUNEBASELINE() changes one setting at a time, keeps a
%   change if it improves the score, and repeats until no setting changes
%   (at most three passes). Every candidate runs all five scenarios.
%
%   Candidates are ranked, in this order, by
%     1. total minutes outside the temperature limits,
%     2. chiller starts above 48 per day (compressor wear),
%     3. total carbon footprint.
%
%   The search always starts from the same initial settings, so it can be
%   repeated. Afterwards it also tries values beyond the edges of the grid.
%
%   HISTORY is saved to docs/results/baseline_tuning.csv. The run takes
%   several minutes.

root = fileparts(fileparts(mfilename('fullpath')));
historyFile = fullfile(root, 'docs', 'results', 'baseline_tuning.csv');
scenarios = ["s1_nominal", "s2_peak_load", "s3_heat_wave", "s4_load_spike", "s5_worst_case"];
profiles = arrayfun(@(s) readtable(fullfile(root, 'data', 'sample', s + ".csv")), ...
    scenarios, 'UniformOutput', false);
plant = plantParameters();

search = {
    'chillerLevel', [0.4 0.5 0.6 0.7 0.8 1]
    'chillerSetpoint', [28.5 29 29.5 30 30.5 31]
    'pumpSpeed', [0.6 0.7 0.85 1]
    'fanSetpoint', [26 27 28 29]
    'fanLevel', [0.6 0.8 1]
    'hysteresis', [0.3 0.5 1]};

best = struct('sampleTime', 60, 'hysteresis', 0.5, 'pumpSpeed', 0.85, ...
    'fanSetpoint', 28, 'fanLevel', 1, 'chillerSetpoint', 30, 'chillerLevel', 0.5);
history = table();
[bestScore, history] = evaluate(best, profiles, plant, history);

for pass = 1:3
    changed = false;
    for k = 1:size(search, 1)
        name = search{k, 1};
        for value = search{k, 2}
            candidate = best;
            candidate.(name) = value;
            [score, history] = evaluate(candidate, profiles, plant, history);
            if isBetter(score, bestScore)
                best = candidate;
                bestScore = score;
                changed = true;
            end
        end
        writetable(history, historyFile);
        fprintf('pass %d, %-15s best %.2f | outside %.0f min, CO2 %.0f kg\n', ...
            pass, name, best.(name), bestScore(1), bestScore(3));
    end
    if ~changed
        break
    end
end
% Values just outside the grid, to check that no optimum was cut off.
edgeChecks = {'hysteresis', 1.5; 'hysteresis', 2; 'fanSetpoint', 25; ...
    'fanSetpoint', 25.5; 'chillerSetpoint', 29.75; 'chillerLevel', 0.9; ...
    'chillerSetpoint', 28; 'chillerSetpoint', 31.5; 'fanLevel', 0.4; 'chillerLevel', 0.3};
start = best;
for k = 1:size(edgeChecks, 1)
    candidate = start;
    candidate.(edgeChecks{k, 1}) = edgeChecks{k, 2};
    [score, history] = evaluate(candidate, profiles, plant, history);
    if isBetter(score, bestScore)
        best = candidate;
        bestScore = score;
        warning('tuneBaseline:edge', 'Better value outside the grid: %s.', edgeChecks{k, 1});
    end
end
writetable(history, historyFile);
disp(best);
end

function [score, history] = evaluate(candidate, profiles, plant, history)
%EVALUATE Score one candidate, reusing the result if it was run before.
settings = struct2table(candidate);
if ~isempty(history)
    seen = ismember(history(:, settings.Properties.VariableNames), settings);
    if any(seen)
        row = history(find(seen, 1), :);
        score = [row.timeOutside_min, row.excessStarts, row.totalCO2_kg];
        return
    end
end
[~, metrics] = simulateBaseline(profiles, candidate, plant);
timeOutside_min = round(sum(metrics.timeOutside_min));
excessStarts = sum(max(metrics.chillerStarts - 48, 0));
totalCO2_kg = sum(metrics.totalCO2_kg);
maxServerTemp_degC = max(metrics.maxServerTemp_degC);
history = [history; [settings, table(timeOutside_min, excessStarts, totalCO2_kg, maxServerTemp_degC)]];
score = [timeOutside_min, excessStarts, totalCO2_kg];
end

function better = isBetter(score, reference)
%ISBETTER Lexicographic comparison with a small margin on carbon.
if score(1) ~= reference(1)
    better = score(1) < reference(1);
elseif score(2) ~= reference(2)
    better = score(2) < reference(2);
else
    better = score(3) < reference(3) - 0.5;
end
end
