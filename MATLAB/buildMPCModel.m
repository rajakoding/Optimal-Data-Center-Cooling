function modelFile = buildMPCModel()
%BUILDMPCMODEL Create Simulink/mpcControl.slx.
%   MODELFILE = BUILDMPCMODEL() builds the closed loop made of a Nonlinear
%   MPC Controller block and a reference to dataCenterPlant, and saves it.
%   The third model input, forecast, is made by makePreview.

setupCode = ['plant = plantParameters(); mpcSettings = mpcParameters(); ' ...
    '[mpcController, mpcParamsBus, mpcWeights] = createMPC(mpcSettings);'];
modelFile = buildClosedLoop('mpcControl', setupCode, @addController);
end

function addController(model)
%ADDCONTROLLER MPC subsystem with sampled measurements and the forecast.
path = [model '/Controller'];
add_block('simulink/Ports & Subsystems/Subsystem', path, 'Position', [230 140 330 280]);
Simulink.SubSystem.deleteContents(path);
addInside(path);

add_block('simulink/Sources/In1', [model '/forecast'], 'Position', [40 143 70 157], ...
    'PortDimensions', '[mpcSettings.horizon+1 2]', 'SampleTime', 'mpcSettings.sampleTime', ...
    'Interpolate', 'off');

% Measurements, delayed one minute like in the other controllers
sensors = {
    'SampledServer', 1, 'plant.server.initialTemp + 273.15'
    'SampledReturn', 3, 'plant.coolant.initialTemp + 273.15'
    'SampledSupply', 2, 'plant.coolant.initialTemp + 273.15'
    'SampledChiller', 10, '0'};
for k = 1:size(sensors, 1)
    add_block('simulink/Discrete/Unit Delay', [model '/' sensors{k, 1}], ...
        'SampleTime', '60', 'InitialCondition', sensors{k, 3}, ...
        'Position', [160 390 + 50*k 195 425 + 50*k]);
    add_line(model, sprintf('Plant/%d', sensors{k, 2}), [sensors{k, 1} '/1'], 'autorouting', 'smart');
    add_line(model, [sensors{k, 1} '/1'], sprintf('Controller/%d', k), 'autorouting', 'smart');
end
add_line(model, 'forecast/1', 'Controller/5', 'autorouting', 'smart');
end

function addInside(path)
%ADDINSIDE Blocks of the controller subsystem.
names = {'T_server_K', 'T_return_K', 'T_supply_K', 'Q_chiller_W'};
add_block('simulink/Signal Routing/Mux', [path '/State'], 'Inputs', '4', ...
    'Position', [240 40 245 200]);
for k = 1:4
    top = 5 + 45*k;
    add_block('simulink/Sources/In1', [path '/' names{k}], 'Position', [30 top 60 top + 14]);
    add_block('simulink/Discrete/Zero-Order Hold', [path '/Hold' num2str(k)], ...
        'SampleTime', 'mpcSettings.sampleTime', 'Position', [90 top - 5 120 top + 20]);
    if k < 4   % kelvin to degC
        add_block('simulink/Math Operations/Bias', [path '/Unit' num2str(k)], ...
            'Bias', '-273.15', 'Position', [150 top - 5 200 top + 20]);
    else       % W to kW
        add_block('simulink/Math Operations/Gain', [path '/Unit' num2str(k)], ...
            'Gain', '0.001', 'Position', [150 top - 5 200 top + 20]);
    end
    add_line(path, [names{k} '/1'], ['Hold' num2str(k) '/1']);
    add_line(path, ['Hold' num2str(k) '/1'], ['Unit' num2str(k) '/1']);
    add_line(path, ['Unit' num2str(k) '/1'], ['State/' num2str(k)], 'autorouting', 'smart');
end
add_block('simulink/Sources/In1', [path '/forecast'], 'Position', [30 323 60 337]);

add_block('mpclib/Nonlinear MPC Controller', [path '/MPC'], 'Position', [360 80 480 340]);
set_param([path '/MPC'], 'nlmpcobj', 'mpcController', 'md_enabled', 'on', 'param_enabled', 'on');
add_block('simulink/Sources/Constant', [path '/Reference'], 'Value', 'zeros(1,4)', 'VectorParams1D', 'off', ...
    'SampleTime', 'mpcSettings.sampleTime', 'Position', [270 210 310 230]);
add_block('simulink/Discrete/Unit Delay', [path '/LastMove'], ...
    'SampleTime', 'mpcSettings.sampleTime', 'InitialCondition', '[0.5;0]', ...
    'Position', [270 250 310 280]);
add_block('simulink/Sources/Constant', [path '/Weights'], 'Value', 'mpcWeights', ...
    'SampleTime', 'mpcSettings.sampleTime', 'Position', [180 380 240 400]);
add_block('simulink/Signal Routing/Bus Creator', [path '/Parameters'], 'Inputs', '1', ...
    'OutDataTypeStr', 'Bus: mpcParamsBus', 'NonVirtualBus', 'on', ...
    'Position', [290 370 295 410]);
addEstimator(path);
line = add_line(path, 'Disturbance/1', 'Parameters/1', 'autorouting', 'smart');
set_param(line, 'Name', 'p1');

add_line(path, 'State/1', 'MPC/1', 'autorouting', 'smart');
add_line(path, 'Reference/1', 'MPC/2', 'autorouting', 'smart');
add_line(path, 'LastMove/1', 'MPC/3', 'autorouting', 'smart');
add_line(path, 'forecast/1', 'MPC/4', 'autorouting', 'smart');
add_line(path, 'Parameters/1', 'MPC/5', 'autorouting', 'smart');
add_line(path, 'MPC/1', 'LastMove/1', 'autorouting', 'smart');

add_block('simulink/Signal Routing/Demux', [path '/Commands'], 'Outputs', '2', ...
    'Position', [520 120 525 220]);
add_line(path, 'MPC/1', 'Commands/1', 'autorouting', 'smart');
% The compressor cannot run below its minimum load, so apply the plant's rule.
block = [path '/MinimumLoad'];
add_block('simulink/User-Defined Functions/MATLAB Function', block, 'Position', [560 180 640 220]);
chart = find(sfroot, '-isa', 'Stateflow.EMChart', 'Path', block);
chart.Script = strjoin({
    'function applied = MinimumLoad(command, plant)'
    'minLoad = plant.chiller.minLoad;'
    'applied = min(max(command, 0), 1);'
    'if applied < minLoad/2'
    '    applied = 0;'
    'elseif applied < minLoad'
    '    applied = minLoad;'
    'end'}, newline);
data = find(chart, '-isa', 'Stateflow.Data', 'Name', 'plant');
data.Scope = 'Parameter';
data.Tunable = false;
chart.Name = 'MinimumLoad';
add_block('simulink/Sources/Constant', [path '/PumpSpeed'], 'Value', '1', ...
    'SampleTime', 'mpcSettings.sampleTime', 'Position', [560 40 600 60]);

outputs = {'pumpCommand', 'PumpSpeed/1', 43; 'fanCommand', 'Commands/1', 138; ...
    'chillerCommand', 'MinimumLoad/1', 193};
add_line(path, 'Commands/2', 'MinimumLoad/1', 'autorouting', 'smart');
for k = 1:3
    add_block('simulink/Sinks/Out1', [path '/' outputs{k, 1}], ...
        'Position', [690 outputs{k, 3} 720 outputs{k, 3} + 14]);
    add_line(path, outputs{k, 2}, [outputs{k, 1} '/1'], 'autorouting', 'smart');
end
Simulink.BlockDiagram.arrangeSystem(path);
end

function addEstimator(path)
%ADDESTIMATOR Block that appends the estimated model error to the parameters.
block = [path '/Disturbance'];
add_block('simulink/User-Defined Functions/MATLAB Function', block, 'Position', [180 420 270 500]);
chart = find(sfroot, '-isa', 'Stateflow.EMChart', 'Path', block);
chart.Script = strjoin({
    'function parameters = Disturbance(x, lastMove, preview, weights, gain, plant)'
    'parameters = estimateDisturbance(x, lastMove, preview, weights, gain, plant);'}, newline);
data = find(chart, '-isa', 'Stateflow.Data', 'Name', 'plant');
data.Scope = 'Parameter';
data.Tunable = false;
% Sizes cannot be inferred through the prediction model, so state them.
sizes = {'x', '4'; 'preview', '[mpcSettings.horizon+1 2]'; ...
    'weights', '[11 1]'; 'parameters', '[11 1]'};
for k = 1:size(sizes, 1)
    data = find(chart, '-isa', 'Stateflow.Data', 'Name', sizes{k, 1});
    data.Props.Array.Size = sizes{k, 2};
end
chart.Name = 'Disturbance';
add_block('simulink/Sources/Constant', [path '/DisturbanceGain'], ...
    'Value', 'mpcSettings.disturbanceGain', 'SampleTime', 'mpcSettings.sampleTime', ...
    'Position', [60 470 130 490]);
add_line(path, 'State/1', 'Disturbance/1', 'autorouting', 'smart');
add_line(path, 'LastMove/1', 'Disturbance/2', 'autorouting', 'smart');
add_line(path, 'forecast/1', 'Disturbance/3', 'autorouting', 'smart');
add_line(path, 'Weights/1', 'Disturbance/4', 'autorouting', 'smart');
add_line(path, 'DisturbanceGain/1', 'Disturbance/5', 'autorouting', 'smart');
end
