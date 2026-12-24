function [results, metrics] = simulateClosedLoop(model, profiles, settings, plant, extraInputs)
%SIMULATECLOSEDLOOP Run a closed loop model on one or more scenarios.
%   [RESULTS, METRICS] = SIMULATECLOSEDLOOP(MODEL, PROFILES, SETTINGS, PLANT)
%   simulates MODEL for each table in the cell array PROFILES. Each field of
%   the struct SETTINGS becomes a variable of that name. RESULTS is a cell
%   array of tables and METRICS has one row per profile.
%
%   EXTRAINPUTS{k} is a cell array of timeseries for further model inputs of
%   scenario k.

arguments
    model (1,:) char
    profiles cell
    settings (1,1) struct
    plant (1,1) struct
    extraInputs cell = {}
end

root = fileparts(fileparts(mfilename('fullpath')));
addpath(fullfile(root, 'Simulink'));   % for the referenced plant model
load_system(fullfile(root, 'Simulink', [model '.slx']));

names = fieldnames(settings);
simIn(1:numel(profiles)) = Simulink.SimulationInput(model);
for k = 1:numel(profiles)
    profile = profiles{k};
    dataset = Simulink.SimulationData.Dataset;
    dataset = dataset.addElement(timeseries(profile.utilization, profile.time_s), 'utilization');
    dataset = dataset.addElement(timeseries(profile.ambient_degC, profile.time_s), 'ambient_degC');
    if ~isempty(extraInputs)
        for j = 1:numel(extraInputs{k})
            dataset = dataset.addElement(extraInputs{k}{j}, extraInputs{k}{j}.Name);
        end
    end
    simIn(k) = simIn(k).setExternalInput(dataset);
    simIn(k) = simIn(k).setVariable('plant', plant);
    for j = 1:numel(names)
        simIn(k) = simIn(k).setVariable(names{j}, settings.(names{j}));
    end
    simIn(k) = simIn(k).setModelParameter('StartTime', num2str(profile.time_s(1)), ...
        'StopTime', num2str(profile.time_s(end)));
end
simOut = sim(simIn, 'ShowProgress', 'off');

results = cell(numel(profiles), 1);
rows = cell(numel(profiles), 1);
for k = 1:numel(profiles)
    assert(isempty(simOut(k).ErrorMessage), '%s', simOut(k).ErrorMessage);
    results{k} = logsToTable(profiles{k}, simOut(k).yout);
    rows{k} = computeMetrics(results{k}, plant);
end
metrics = vertcat(rows{:});
end
