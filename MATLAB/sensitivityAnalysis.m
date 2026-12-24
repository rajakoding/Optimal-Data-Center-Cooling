function results = sensitivityAnalysis(controllers)
%SENSITIVITYANALYSIS Effect of wrong equipment assumptions on each controller.
%   RESULTS = SENSITIVITYANALYSIS() changes one assumed plant parameter at a
%   time and runs scenarios S1 and S5 with unchanged controllers, including
%   the prediction model of the MPC. This also tests how each controller copes
%   when the plant differs from what it was tuned or modelled for.
%
%   RESULTS = SENSITIVITYANALYSIS(CONTROLLERS) runs only the named ones.
%   Results are saved to docs/results/sensitivity_<name>.csv.

arguments
    controllers (1,:) string = ["baseline", "pi", "mpc_forecast"]
end

root = fileparts(fileparts(mfilename('fullpath')));
profiles = loadScenarios();
profiles = profiles([1 5]);
planned = loadScenarios();
planned = planned([1 2]);

% name, equipment, parameter, factor
cases = {
    "nominal", "", "", 1
    "chiller efficiency -33 %", "chiller", "carnotFraction", 2/3
    "chiller efficiency +33 %", "chiller", "carnotFraction", 4/3
    "dry cooler 30 % smaller", "dryCooler", "nominalUA", 0.7
    "dry cooler 30 % larger", "dryCooler", "nominalUA", 1.3
    "dry cooler fan power x2", "dryCooler", "maxFanPower", 2
    "server thermal resistance -10 %", "server", "thermalResistance", 0.9
    "server thermal resistance +10 %", "server", "thermalResistance", 1.1};

results = table();
for name = controllers
    for k = 1:size(cases, 1)
        plant = plantParameters();
        if cases{k, 2} ~= ""
            plant.(cases{k, 2}).(cases{k, 3}) = plant.(cases{k, 2}).(cases{k, 3}) * cases{k, 4};
        end
        [~, metrics] = runController(name, profiles, planned, plant);
        results = [results; table(name, cases{k, 1}, sum(metrics.coolingEnergy_kWh), ...
            sum(metrics.totalCO2_kg), sum(metrics.timeOutside_min), ...
            max(metrics.maxServerTemp_degC), 'VariableNames', {'controller', 'change', ...
            'coolingEnergy_kWh', 'totalCO2_kg', 'timeOutside_min', 'maxServerTemp_degC'})]; %#ok<AGROW>
        fprintf('%s, %s done\n', name, cases{k, 1});
    end
    writetable(results(results.controller == name, :), ...
        fullfile(root, 'docs', 'results', "sensitivity_" + name + ".csv"));
end
end
