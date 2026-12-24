function results = simulatePlant(profile, commands, plant)
%SIMULATEPLANT Simulate the cooling plant for one load and weather profile.
%   RESULTS = SIMULATEPLANT(PROFILE, COMMANDS) simulates dataCenterPlant.
%   PROFILE is a table with time_s, utilization and ambient_degC.
%   COMMANDS is a struct with fields pump (0.4-1), fan (0-1) and chiller
%   (0-1), each a scalar or a column with one value per profile row.
%
%   RESULTS = SIMULATEPLANT(PROFILE, COMMANDS, PLANT) uses other parameters.
%
%   RESULTS is a table on the profile time points. Temperatures are in degC,
%   flow in kg/s and power in W.

arguments
    profile table
    commands (1,1) struct
    plant (1,1) struct = plantParameters()
end

model = 'dataCenterPlant';
projectRoot = fileparts(fileparts(mfilename('fullpath')));
load_system(fullfile(projectRoot, 'Simulink', [model '.slx']));

time = profile.time_s;
onTime = @(value) value .* ones(size(time));
inputs = {
    'utilization', profile.utilization
    'ambient_degC', profile.ambient_degC
    'pumpCommand', onTime(commands.pump)
    'fanCommand', onTime(commands.fan)
    'chillerCommand', onTime(commands.chiller)};

dataset = Simulink.SimulationData.Dataset;
for k = 1:size(inputs, 1)
    dataset = dataset.addElement(timeseries(inputs{k, 2}, time), inputs{k, 1});
end

simIn = Simulink.SimulationInput(model);
simIn = simIn.setExternalInput(dataset);
simIn = simIn.setVariable('plant', plant);
simIn = simIn.setModelParameter('StartTime', num2str(time(1)), ...
    'StopTime', num2str(time(end)));
simOut = sim(simIn);

results = logsToTable(profile, simOut.yout);
end
