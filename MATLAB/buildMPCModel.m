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
    'Position', [300 30 305 270]);
for k = 1:4
    top = 60*k - 7;
    add_block('simulink/Sources/In1', [path '/' names{k}], 'Position', [30 top 60 top + 14]);
    add_block('simulink/Discrete/Zero-Order Hold', [path '/Hold' num2str(k)], ...
        'SampleTime', 'mpcSettings.sampleTime', 'Position', [100 top - 8 130 top + 22]);
    if k < 4   % kelvin to degC
        add_block('simulink/Math Operations/Bias', [path '/Unit' num2str(k)], ...
            'Bias', '-273.15', 'Position', [170 top - 8 230 top + 22]);
    else       % W to kW
        add_block('simulink/Math Operations/Gain', [path '/Unit' num2str(k)], ...
            'Gain', '0.001', 'Position', [170 top - 8 230 top + 22]);
    end
    add_line(path, [names{k} '/1'], ['Hold' num2str(k) '/1']);
    add_line(path, ['Hold' num2str(k) '/1'], ['Unit' num2str(k) '/1']);
    add_line(path, ['Unit' num2str(k) '/1'], ['State/' num2str(k)]);
end
add_block('simulink/Sources/In1', [path '/forecast'], 'Position', [30 313 60 327]);

add_block('mpclib/Nonlinear MPC Controller', [path '/MPC'], 'Position', [520 122 660 402]);
set_param([path '/MPC'], 'nlmpcobj', 'mpcController', 'md_enabled', 'on', 'param_enabled', 'on');
add_block('simulink/Sources/Constant', [path '/Reference'], 'Value', 'zeros(1,4)', 'VectorParams1D', 'off', ...
    'SampleTime', 'mpcSettings.sampleTime', 'Position', [390 191 460 221]);
add_block('simulink/Discrete/Unit Delay', [path '/LastMove'], ...
    'SampleTime', 'mpcSettings.sampleTime', 'InitialCondition', '[0.5;0]', ...
    'Position', [715 345 750 379]);
add_block('simulink/Sources/Constant', [path '/Weights'], 'Value', 'mpcWeights', ...
    'SampleTime', 'mpcSettings.sampleTime', 'Position', [110 0 190 24]);
add_block('simulink/Signal Routing/Bus Creator', [path '/Parameters'], 'Inputs', '1', ...
    'OutDataTypeStr', 'Bus: mpcParamsBus', 'NonVirtualBus', 'on', ...
    'Position', [420 650 425 690]);
addEstimator(path);

add_block('simulink/Signal Routing/Demux', [path '/Commands'], 'Outputs', '2', ...
    'Position', [760 202 765 322]);
% The compressor cannot run below its minimum load, so apply the plant's rule.
block = [path '/MinimumLoad'];
add_block('simulink/User-Defined Functions/MATLAB Function', block, 'Position', [800 270 940 314]);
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
    'SampleTime', 'mpcSettings.sampleTime', 'Position', [800 135 840 165]);

outputs = {'pumpCommand', 'PumpSpeed/1', 143; 'fanCommand', 'Commands/1', 225; ...
    'chillerCommand', 'MinimumLoad/1', 285};
for k = 1:3
    add_block('simulink/Sinks/Out1', [path '/' outputs{k, 1}], ...
        'Position', [1000 outputs{k, 3} 1030 outputs{k, 3} + 14]);
    add_line(path, outputs{k, 2}, [outputs{k, 1} '/1']);
end

% The main path from left to right
add_line(path, 'State/1', 'MPC/1');
add_line(path, 'MPC/1', 'Commands/1');
add_line(path, 'MPC/1', 'LastMove/1', 'autorouting', 'smart');
add_line(path, 'Commands/2', 'MinimumLoad/1');

% Signals used in two places travel by tag instead of by a long wire.
addTag(path, 'Goto', 'x', 'x', [400 70 460 88]);
add_line(path, 'State/1', 'Goto_x/1', 'autorouting', 'smart');
addTag(path, 'Goto', 'forecast', 'forecast', [110 311 190 329]);
add_line(path, 'forecast/1', 'Goto_forecast/1');
addTag(path, 'Goto', 'lastMove', 'lastMove', [790 353 870 371]);
add_line(path, 'LastMove/1', 'Goto_lastMove/1');

froms = {
    'lastMove', 'MPC', 3
    'forecast', 'MPC', 4
    'x', 'Disturbance', 1
    'lastMove', 'Disturbance', 2
    'forecast', 'Disturbance', 3};
for k = 1:size(froms, 1)
    [tag, target, port] = froms{k, :};
    name = ['From_' tag '_' target];
    left = 370;
    if strcmp(target, 'Disturbance')
        left = 90;
    end
    addTag(path, 'From', [tag '_' target], tag, [left 0 left + 100 18]);
    alignToPort(path, name, target, port);
    add_line(path, [name '/1'], sprintf('%s/%d', target, port));
end
alignToPort(path, 'Reference', 'MPC', 2);
alignToPort(path, 'Weights', 'Disturbance', 4);
alignToPort(path, 'DisturbanceGain', 'Disturbance', 5);
add_line(path, 'Reference/1', 'MPC/2');
add_line(path, 'Weights/1', 'Disturbance/4');
add_line(path, 'DisturbanceGain/1', 'Disturbance/5');
alignToPort(path, 'Parameters', 'Disturbance', 1, 'Outport');
line = add_line(path, 'Disturbance/1', 'Parameters/1');
set_param(line, 'Name', 'p1');
% The MPC block accepts the parameters only from a bus creator wired to it.
line = add_line(path, 'Parameters/1', 'MPC/5');
points = get_param(line, 'Points');
corner = [495 points(1, 2); 495 points(end, 2)];
set_param(line, 'Points', [points(1, :); corner; points(end, :)]);
end

function alignToPort(path, name, target, number, type)
%ALIGNTOPORT Centre a block on the height of a port of another block.
if nargin < 5
    type = 'Inport';
end
ports = get_param([path '/' target], 'PortHandles');
port = get_param(ports.(type)(number), 'Position');
position = get_param([path '/' name], 'Position');
offset = port(2) - (position(2) + position(4))/2;
set_param([path '/' name], 'Position', position + [0 1 0 1]*offset);
end

function addTag(path, type, name, tag, position)
%ADDTAG Add a Goto or From block inside the controller.
add_block(['simulink/Signal Routing/' type], [path '/' type '_' name], ...
    'GotoTag', tag, 'ShowName', 'off', 'Position', position);
end

function addEstimator(path)
%ADDESTIMATOR Block that appends the estimated model error to the parameters.
block = [path '/Disturbance'];
add_block('simulink/User-Defined Functions/MATLAB Function', block, 'Position', [240 540 360 800]);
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
    'Position', [20 0 190 24]);
end
