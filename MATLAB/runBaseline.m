function metrics = runBaseline()
%RUNBASELINE Run all scenarios with the tuned thermostatic controller.
%   METRICS = RUNBASELINE() saves the metrics to
%   docs/results/baseline_metrics.csv and a plot of the worst case to
%   docs/results/baseline_worst_case.png.

root = fileparts(fileparts(mfilename('fullpath')));
resultsFolder = fullfile(root, 'docs', 'results');
plant = plantParameters();
scenarios = ["s1_nominal", "s2_peak_load", "s3_heat_wave", "s4_load_spike", "s5_worst_case"];
profiles = arrayfun(@(s) readtable(fullfile(root, 'data', 'sample', s + ".csv")), ...
    scenarios, 'UniformOutput', false);

[results, metrics] = simulateBaseline(profiles, baselineParameters(), plant);
metrics = [table(scenarios', 'VariableNames', {'scenario'}), metrics];
writetable(metrics, fullfile(resultsFolder, 'baseline_metrics.csv'));
plotControlResults(results{end}, plant, 'Thermostatic baseline, worst case scenario (S5)', ...
    fullfile(resultsFolder, 'baseline_worst_case.png'));
disp(metrics);
end
