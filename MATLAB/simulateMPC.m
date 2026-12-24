function [results, metrics] = simulateMPC(profiles, planned, mode, mpcSettings, plant)
%SIMULATEMPC Run the predictive controller on one or more scenarios.
%   [RESULTS, METRICS] = SIMULATEMPC(PROFILES, PLANNED, MODE) simulates
%   mpcControl for each table in the cell array PROFILES. PLANNED holds the
%   planned load of each scenario and MODE selects the forecast, see
%   makePreview. PLANT changes the simulated plant only; the prediction model
%   of the controller stays the same.

arguments
    profiles cell
    planned cell = profiles
    mode (1,1) string = "forecast"
    mpcSettings (1,1) struct = mpcParameters()
    plant (1,1) struct = plantParameters()
end

[controller, paramsBus, weights] = createMPC(mpcSettings);
assignin('base', 'mpcParamsBus', paramsBus);
settings = struct('mpcSettings', mpcSettings, 'mpcController', controller, ...
    'mpcWeights', weights);
forecasts = cell(size(profiles));
for k = 1:numel(profiles)
    forecasts{k} = {makePreview(profiles{k}, planned{k}, mode, ...
        mpcSettings.horizon, mpcSettings.sampleTime, k)};
end
[results, metrics] = simulateClosedLoop('mpcControl', profiles, settings, plant, forecasts);
end
