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
layoutClosedLoop(model, names);
save_system(model, modelFile);
end

function layoutClosedLoop(model, names)
%LAYOUTCLOSEDLOOP Controller on the left, plant in the middle, outputs on the
%   right. Feedback travels by signal tags, so that no wire crosses the diagram.

% Remember what feeds each controller input before the wires are redrawn.
lines = get_param([model '/Controller'], 'LineHandles');
count = numel(lines.Inport);
feeds = strings(1, count);      % block connected to the input
plantPort = zeros(1, count);    % plant output behind a sampled input, or 0
for k = 1:count
    source = get_param(lines.Inport(k), 'SrcBlockHandle');
    feeds(k) = get_param(source, 'Name');
    if strcmp(get_param(source, 'BlockType'), 'UnitDelay')
        input = get_param(source, 'LineHandles');
        plantPort(k) = get_param(get_param(input.Inport, 'SrcPortHandle'), 'PortNumber');
    end
end
wires = find_system(model, 'FindAll', 'on', 'SearchDepth', 1, 'Type', 'line');
for k = 1:numel(wires)
    if ishandle(wires(k))
        delete_line(wires(k));
    end
end

set_param([model '/Plant'], 'Position', [620 40 860 640], 'ContentPreviewEnabled', 'off');
set_param([model '/Controller'], 'Position', [300 280 440 640], ...
    'ContentPreviewEnabled', 'off');
set_param([model '/utilization'], 'Position', [500 93 530 107]);
set_param([model '/ambient_degC'], 'Position', [500 213 530 227]);
add_line(model, 'utilization/1', 'Plant/1');
add_line(model, 'ambient_degC/1', 'Plant/2');

% Commands: straight into the plant, and by tag to their logged outputs
for k = 1:3
    name = names{10 + k};
    add_line(model, sprintf('Controller/%d', k), sprintf('Plant/%d', k + 2));
    y = portHeight(model, 'Controller', 'Outport', k);
    addTag(model, 'Goto', name, [490 y+30 590 y+48]);
    add_line(model, sprintf('Controller/%d', k), ['Goto_' name '/1'], 'autorouting', 'smart');
    y = 610 + 60*k;
    addTag(model, 'From', name, [890 y-9 990 y+9]);
    set_param([model '/out_' name], 'Position', [1180 y-7 1210 y+7]);
    handle = add_line(model, ['From_' name '/1'], ['out_' name '/1']);
    set_param(handle, 'Name', name);
end

% Plant outputs: straight to the right
for j = 1:10
    y = portHeight(model, 'Plant', 'Outport', j);
    set_param([model '/out_' names{j}], 'Position', [1080 y-7 1110 y+7]);
    handle = add_line(model, sprintf('Plant/%d', j), ['out_' names{j} '/1']);
    set_param(handle, 'Name', names{j});
end

% Controller inputs
for k = 1:count
    y = portHeight(model, 'Controller', 'Inport', k);
    block = char(feeds(k));
    if plantPort(k) == 0
        set_param([model '/' block], 'Position', [180 y-7 210 y+7]);
        add_line(model, [block '/1'], sprintf('Controller/%d', k));
    else
        name = names{plantPort(k)};
        set_param([model '/' block], 'Position', [180 y-17 215 y+18]);
        addTag(model, 'From', name, [50 y-9 140 y+9]);
        add_line(model, ['From_' name '/1'], [block '/1']);
        add_line(model, [block '/1'], sprintf('Controller/%d', k));
        source = portHeight(model, 'Plant', 'Outport', plantPort(k));
        addTag(model, 'Goto', name, [920 source+22 1010 source+40]);
        add_line(model, sprintf('Plant/%d', plantPort(k)), ['Goto_' name '/1'], ...
            'autorouting', 'smart');
    end
end
end

function addTag(model, type, name, position)
%ADDTAG Add a Goto or From block for one signal.
add_block(['simulink/Signal Routing/' type], [model '/' type '_' name], ...
    'GotoTag', name, 'ShowName', 'off', 'Position', position);
end

function y = portHeight(model, block, type, number)
%PORTHEIGHT Vertical position of an input or output port.
ports = get_param([model '/' block], 'PortHandles');
position = get_param(ports.(type)(number), 'Position');
y = position(2);
end
