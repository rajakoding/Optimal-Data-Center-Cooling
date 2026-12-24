function modelFile = buildPIModel()
%BUILDPIMODEL Create Simulink/piControl.slx.
%   MODELFILE = BUILDPIMODEL() builds the closed loop made of a PI controller
%   and a reference to dataCenterPlant, and saves it.
%
%   The controller acts on whichever temperature is closest to its setpoint,
%   coolant supply or server. Its output from 0 to 3 is split: the first third
%   drives the dry cooler fan up to piSettings.fanMax, the second the chiller,
%   and the last, used only when the chiller is at full load, the rest of the
%   fan. An override stops it from cooling the supply below
%   piSettings.minSupply. It uses no forecast.

modelFile = buildClosedLoop('piControl', ...
    'plant = plantParameters(); piSettings = piParameters();', @addController);
end

function addController(model)
%ADDCONTROLLER PI subsystem fed by the two sampled temperatures.
path = [model '/Controller'];
add_block('simulink/Ports & Subsystems/Subsystem', path, 'Position', [230 140 330 280]);
Simulink.SubSystem.deleteContents(path);

inputs = {'T_supply_K', 'supplySetpoint', 40; 'T_server_K', 'serverSetpoint', 110};
for k = 1:2
    top = inputs{k, 3};
    add_block('simulink/Sources/In1', [path '/' inputs{k, 1}], 'Position', [30 top 60 top + 14]);
    add_block('simulink/Math Operations/Bias', [path '/Error' num2str(k)], ...
        'Bias', ['-273.15 - piSettings.' inputs{k, 2}], 'Position', [100 top - 5 180 top + 20]);
    add_line(path, [inputs{k, 1} '/1'], ['Error' num2str(k) '/1']);
end
add_block('simulink/Math Operations/MinMax', [path '/WorstError'], 'Function', 'max', ...
    'Inputs', '2', 'Position', [220 60 250 100]);
add_block('simulink/Math Operations/Bias', [path '/ColdMargin'], ...
    'Bias', '-273.15 - piSettings.minSupply', 'Position', [100 150 180 175]);
add_block('simulink/Math Operations/MinMax', [path '/Override'], 'Function', 'min', ...
    'Inputs', '2', 'Position', [260 60 280 100]);
add_block('simulink/Discrete/Discrete PID Controller', [path '/PI'], 'Position', [290 60 350 100]);
set_param([path '/PI'], 'Controller', 'PI', 'Form', 'Parallel', ...
    'P', 'piSettings.Kp', 'I', 'piSettings.Kp/piSettings.Ti', ...
    'SampleTime', 'piSettings.sampleTime', 'InitialConditionForIntegrator', '1', ...
    'LimitOutput', 'on', 'UpperSaturationLimit', '3', 'LowerSaturationLimit', '0', ...
    'AntiWindupMode', 'clamping');
add_block('simulink/Discontinuities/Saturation', [path '/FanRange'], ...
    'LowerLimit', '0', 'UpperLimit', '1', 'Position', [420 60 450 90]);
add_block('simulink/Math Operations/Gain', [path '/FanLimit'], 'Gain', 'piSettings.fanMax', ...
    'Position', [480 60 510 90]);
add_block('simulink/Math Operations/Bias', [path '/LastThird'], 'Bias', '-2', ...
    'Position', [390 200 420 230]);
add_block('simulink/Discontinuities/Saturation', [path '/ReserveRange'], ...
    'LowerLimit', '0', 'UpperLimit', '1', 'Position', [450 200 480 230]);
add_block('simulink/Math Operations/Gain', [path '/FanReserve'], 'Gain', '1 - piSettings.fanMax', ...
    'Position', [510 200 540 230]);
add_block('simulink/Math Operations/Sum', [path '/FanSum'], 'Inputs', '++', ...
    'Position', [560 65 580 85]);
add_block('simulink/Math Operations/Bias', [path '/SecondHalf'], 'Bias', '-1', ...
    'Position', [390 135 420 165]);
add_block('simulink/Discontinuities/Saturation', [path '/ChillerRange'], ...
    'LowerLimit', '0', 'UpperLimit', '1', 'Position', [450 135 480 165]);
add_block('simulink/Sources/Constant', [path '/PumpSpeed'], 'Value', 'piSettings.pumpSpeed', ...
    'SampleTime', 'piSettings.sampleTime', 'Position', [390 5 480 35]);

add_line(path, 'Error1/1', 'WorstError/1', 'autorouting', 'smart');
add_line(path, 'Error2/1', 'WorstError/2', 'autorouting', 'smart');
add_line(path, 'WorstError/1', 'Override/1');
add_line(path, 'T_supply_K/1', 'ColdMargin/1', 'autorouting', 'smart');
add_line(path, 'ColdMargin/1', 'Override/2', 'autorouting', 'smart');
add_line(path, 'Override/1', 'PI/1', 'autorouting', 'smart');
add_line(path, 'PI/1', 'FanRange/1', 'autorouting', 'smart');
add_line(path, 'FanRange/1', 'FanLimit/1');
add_line(path, 'FanLimit/1', 'FanSum/1', 'autorouting', 'smart');
add_line(path, 'PI/1', 'LastThird/1', 'autorouting', 'smart');
add_line(path, 'LastThird/1', 'ReserveRange/1');
add_line(path, 'ReserveRange/1', 'FanReserve/1');
add_line(path, 'FanReserve/1', 'FanSum/2', 'autorouting', 'smart');
add_line(path, 'PI/1', 'SecondHalf/1', 'autorouting', 'smart');
add_line(path, 'SecondHalf/1', 'ChillerRange/1');

outputs = {'pumpCommand', 'PumpSpeed', 13; 'fanCommand', 'FanSum', 68; ...
    'chillerCommand', 'ChillerRange', 143};
for k = 1:3
    add_block('simulink/Sinks/Out1', [path '/' outputs{k, 1}], ...
        'Position', [640 outputs{k, 3} 670 outputs{k, 3} + 14]);
    add_line(path, [outputs{k, 2} '/1'], [outputs{k, 1} '/1']);
end

% Sampled temperatures from the plant
sensors = {'SampledSupply', 2; 'SampledServer', 1};
initial = {'plant.coolant.initialTemp', 'plant.server.initialTemp'};
for k = 1:2
    add_block('simulink/Discrete/Unit Delay', [model '/' sensors{k, 1}], ...
        'SampleTime', 'piSettings.sampleTime', ...
        'InitialCondition', [initial{k} ' + 273.15'], ...
        'Position', [160 390 + 50*k 195 425 + 50*k]);
    add_line(model, sprintf('Plant/%d', sensors{k, 2}), [sensors{k, 1} '/1'], 'autorouting', 'smart');
    add_line(model, [sensors{k, 1} '/1'], sprintf('Controller/%d', k), 'autorouting', 'smart');
end
end
