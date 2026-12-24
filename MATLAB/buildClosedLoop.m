function modelFile = buildClosedLoop(model, setupCode, addController)
%BUILDCLOSEDLOOP Create a closed loop model around dataCenterPlant.
%   MODELFILE = BUILDCLOSEDLOOP(MODEL, SETUPCODE, ADDCONTROLLER) builds
%   Simulink/MODEL.slx. SETUPCODE is run when the model is opened, after
%   MATLAB/ and Simulink/ are on the path. ADDCONTROLLER(MODEL) must add a
%   block named Controller whose first three outputs are the pump, fan and
%   chiller commands, and wire its inputs.
%
%   All plant outputs and the three commands are logged.

projectRoot = fileparts(fileparts(mfilename('fullpath')));
modelFolder = fullfile(projectRoot, 'Simulink');
modelFile = fullfile(modelFolder, [model '.slx']);
addpath(modelFolder);

load_system(fullfile(modelFolder, 'dataCenterPlant.slx'));
if bdIsLoaded(model)
    close_system(model, 0);
end
new_system(model);

pathCode = ['root = fileparts(fileparts(get_param(''' model ''', ''FileName''))); ' ...
    'addpath(fullfile(root, ''MATLAB''), fullfile(root, ''Simulink'')); clear root; '];
set_param(model, 'PostLoadFcn', [pathCode setupCode]);
evalin('base', setupCode);

add_block('simulink/Sources/In1', [model '/utilization'], 'Position', [40 43 70 57]);
add_block('simulink/Sources/In1', [model '/ambient_degC'], 'Position', [40 93 70 107]);
add_block('simulink/Ports & Subsystems/Model', [model '/Plant'], ...
    'ModelName', 'dataCenterPlant', 'Position', [420 25 640 385]);
add_line(model, 'utilization/1', 'Plant/1');
add_line(model, 'ambient_degC/1', 'Plant/2');

addController(model);
for k = 1:3
    add_line(model, sprintf('Controller/%d', k), sprintf('Plant/%d', k + 2), 'autorouting', 'smart');
end

plantOutputs = {'T_server', 'T_supply', 'T_return', 'mdot', 'P_IT', 'P_pump', ...
    'P_fan', 'P_chiller', 'Q_dry', 'Q_chiller'};
sources = [arrayfun(@(k) sprintf('Plant/%d', k), 1:numel(plantOutputs), 'UniformOutput', false), ...
    {'Controller/1', 'Controller/2', 'Controller/3'}];
names = [plantOutputs, {'pumpCommand', 'fanCommand', 'chillerCommand'}];
for k = 1:numel(names)
    top = 30 + 40*(k - 1);
    add_block('simulink/Sinks/Out1', [model '/out_' names{k}], 'Position', [760 top 790 top + 14]);
    handle = add_line(model, sources{k}, ['out_' names{k} '/1'], 'autorouting', 'smart');
    set_param(handle, 'Name', names{k});
end

set_param(model, 'SolverType', 'Variable-step', 'Solver', 'ode23t', ...
    'RelTol', '1e-4', 'MaxStep', '60', 'StopTime', '86400', ...
    'SaveOutput', 'on', 'OutputSaveName', 'yout', 'SaveFormat', 'Dataset', ...
    'ReturnWorkspaceOutputs', 'on');
Simulink.BlockDiagram.arrangeSystem(model);
save_system(model, modelFile);
end
