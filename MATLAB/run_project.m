function results = run_project(mode)
%RUN_PROJECT One entry point for the data center cooling project.
%   RESULTS = RUN_PROJECT() is the quick run, about five minutes. It simulates
%   the thermostatic baseline and the PI controller on all five scenarios and
%   the MPC on the nominal day, and returns one table of metrics. It does not
%   overwrite the stored results.
%
%   RESULTS = RUN_PROJECT("full") repeats the controller comparison, the
%   performance envelope, the sensitivity analysis, the fault detection study
%   and their figures. It takes a few hours. Controller tuning and model
%   identification have their own scripts (tuneBaseline, tunePI,
%   identifyCoolingModel). For a guided tour, run coolingDemo.
%
%   The Simulink models are already in Simulink/. To build them again, run
%   buildPlantModel, buildBaselineModel, buildPIModel and buildMPCModel.

arguments
    mode (1,1) string {mustBeMember(mode, ["quick", "full"])} = "quick"
end

root = fileparts(fileparts(mfilename('fullpath')));
addpath(fullfile(root, 'MATLAB'), fullfile(root, 'Simulink'));

if mode == "full"
    results = compareControllers();
    plotComparison();
    performanceEnvelope();
    sensitivityAnalysis();
    plotTemperatures();
    faultStudy();
    plotOverview();
    return
end

[profiles, scenarios] = loadScenarios();
planned = profiles([1 2 3 1 2]);
runs = {"baseline", 1:5; "pi", 1:5; "mpc_forecast", 1};
results = table();
for k = 1:size(runs, 1)
    chosen = runs{k, 2};
    fprintf('Running %s on %d scenario(s)...\n', runs{k, 1}, numel(chosen));
    [~, metrics] = runController(runs{k, 1}, profiles(chosen), planned(chosen));
    controller = repmat(runs{k, 1}, numel(chosen), 1);
    scenario = scenarios(chosen)';
    results = [results; [table(controller, scenario), metrics]]; %#ok<AGROW>
end
disp(results(:, {'controller', 'scenario', 'maxServerTemp_degC', 'timeOutside_min', ...
    'coolingEnergy_kWh', 'totalCO2_kg', 'chillerStarts'}));
end
