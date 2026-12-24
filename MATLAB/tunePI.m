function [best, history] = tunePI()
%TUNEPI Tune the PI controller by coordinate search.
%   [BEST, HISTORY] = TUNEPI() uses the same scenarios and ranking as
%   tuneBaseline: minutes outside limits, then chiller starts above 48 per
%   day, then total carbon. Afterwards it also tries values beyond the edges
%   of the grid. HISTORY is saved to docs/results/pi_tuning.csv. The run takes
%   tens of minutes.

root = fileparts(fileparts(mfilename('fullpath')));
historyFile = fullfile(root, 'docs', 'results', 'pi_tuning.csv');
profiles = loadScenarios();
plant = plantParameters();

search = {
    'supplySetpoint', [29.5 30 30.5 31 31.5]
    'serverSetpoint', [72 73 74 74.5]
    'Kp', [0.1 0.3 0.8]
    'Ti', [300 600 1500]
    'pumpSpeed', [0.7 0.85 1]
    'fanMax', [0.6 0.8 1]};

best = struct('sampleTime', 60, 'supplySetpoint', 30.5, 'serverSetpoint', 73, ...
    'Kp', 0.3, 'Ti', 600, 'pumpSpeed', 1, 'fanMax', 1);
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
            writetable(history, historyFile);
        end
        fprintf('pass %d, %-15s best %.2f | outside %.0f min, CO2 %.0f kg\n', ...
            pass, name, best.(name), bestScore(1), bestScore(3));
    end
    if ~changed
        break
    end
end
% Values just outside the grid, to check that no optimum was cut off.
edgeChecks = {'serverSetpoint', 74.8; 'Ti', 3000; 'Kp', 0.05; 'supplySetpoint', 31.8; ...
    'supplySetpoint', 29; 'fanMax', 0.4};
start = best;
for k = 1:size(edgeChecks, 1)
    candidate = start;
    candidate.(edgeChecks{k, 1}) = edgeChecks{k, 2};
    [score, history] = evaluate(candidate, profiles, plant, history);
    if isBetter(score, bestScore)
        warning('tunePI:edge', 'Better value outside the grid: %s.', edgeChecks{k, 1});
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
[~, metrics] = simulatePI(profiles, candidate, plant);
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
