function modelFile = buildPlantModel()
%BUILDPLANTMODEL Create Simulink/dataCenterPlant.slx from scratch.
%   MODELFILE = BUILDPLANTMODEL() builds the data center cooling plant and
%   saves it. Run it again after changing the model structure. Parameter
%   values are read from plantParameters and do not require a rebuild.
%
%   Coolant loop:
%     pump -> server cold plate -> dry cooler -> trim chiller -> buffer -> pump
%
%   Inputs:  utilization (0-1), ambient_degC, pumpCommand (0.4-1),
%            fanCommand (0-1), chillerCommand (0-1)
%   Outputs: see the outputNames list below.

model = 'dataCenterPlant';
projectRoot = fileparts(fileparts(mfilename('fullpath')));
modelFile = fullfile(projectRoot, 'Simulink', [model '.slx']);

load_system({'fl_lib', 'SimscapeFluids_lib', 'nesl_utility', 'simulink'});
if bdIsLoaded(model)
    close_system(model, 0);
end
new_system(model);
load_system(model);

% Opening the model also puts MATLAB/ on the path and loads the parameters.
setupCode = ['addpath(fullfile(fileparts(fileparts(get_param(''dataCenterPlant'', ''FileName''))), ''MATLAB'')); ' ...
    'plant = plantParameters();'];
set_param(model, 'PostLoadFcn', setupCode);
assignin('base', 'plant', plantParameters());

addPhysicalNetwork(model);
addSignals(model);
groupIntoSubsystems(model);
nameSignals(model);

set_param(model, 'SolverType', 'Variable-step', 'Solver', 'ode23t', ...
    'RelTol', '1e-4', 'MaxStep', '60', 'StopTime', '86400', ...
    'SaveOutput', 'on', 'OutputSaveName', 'yout', 'SaveFormat', 'Dataset', ...
    'ReturnWorkspaceOutputs', 'on', ...
    'SimscapeLogType', 'none');   % required when the model is referenced
arrangeAll(model);
save_system(model, modelFile);
end

function addPhysicalNetwork(model)
%ADDPHYSICALNETWORK Coolant loop, pump drive and thermal blocks.
thermal = 'fl_lib/Thermal/';
liquid = 'fl_lib/Thermal Liquid/';
mech = 'fl_lib/Mechanical/';
pipe = [liquid 'Elements/Pipe (TL)'];

% Coolant loop
add(model, 'Pump', 'SimscapeFluids_lib/Thermal Liquid/Pumps & Motors/Centrifugal Pump (TL)', ...
    'head_ref_max_unit', 'm', 'capacity_ref_max_unit', 'l/s', 'omega_ref_analytic_unit', 'rpm', ...
    'head_ref_max', 'plant.pump.maxHead', 'capacity_ref_max', 'plant.pump.maxFlow', ...
    'omega_ref_analytic', 'plant.pump.refSpeedRpm', ...
    'head_ref_nominal_unit', 'm', 'head_ref_nominal', 'plant.pump.nominalHead', ...
    'capacity_ref_nominal_unit', 'l/s', 'capacity_ref_nominal', 'plant.pump.nominalFlow', ...
    'power_ref_nominal_unit', 'kW', 'power_ref_nominal', 'plant.pump.nominalShaftPower', ...
    'T_init_unit', 'degC', ...
    'T_init', 'plant.coolant.initialTemp');
addPipe(model, 'ColdPlate', pipe, 'plant.coolant.coldPlateLength', ...
    'plant.coolant.pipeArea', 'plant.coolant.pipeDiameter');
addPipe(model, 'DryCoolerCoil', pipe, 'plant.coolant.dryCoolerLength', ...
    'plant.coolant.pipeArea', 'plant.coolant.pipeDiameter');
addPipe(model, 'ChillerEvaporator', pipe, 'plant.coolant.chillerLength', ...
    'plant.coolant.pipeArea', 'plant.coolant.pipeDiameter');
addPipe(model, 'BufferTank', pipe, 'plant.coolant.bufferLength', ...
    'plant.coolant.bufferArea', 'sqrt(4*plant.coolant.bufferArea/pi)');
add(model, 'LoopResistance', [liquid 'Elements/Local Restriction (TL)'], ...
    'restriction_type', 'foundation.enum.restriction_type.fixed', ...
    'restriction_area', 'plant.coolant.restrictionArea');
add(model, 'FlowSensor', [liquid 'Sensors/Flow Rate Sensor (TL)']);
add(model, 'SupplySensor', [liquid 'Sensors/Pressure & Temperature Sensor (TL)'], 'temperature', 'true');
add(model, 'ReturnSensor', [liquid 'Sensors/Pressure & Temperature Sensor (TL)'], 'temperature', 'true');
add(model, 'Reservoir', [liquid 'Elements/Reservoir (TL)']);
add(model, 'FluidSettings', [liquid 'Utilities/Thermal Liquid Settings (TL)']);
add(model, 'Solver', 'nesl_utility/Solver Configuration');

% Pump drive with torque measurement
add(model, 'Drive', [mech 'Mechanical Sources/Ideal Angular Velocity Source']);
add(model, 'TorqueSensor', [mech 'Mechanical Sensors/Ideal Torque Sensor']);
add(model, 'MechRef', [mech 'Rotational Elements/Mechanical Rotational Reference']);

% Server heat and thermal mass
add(model, 'ServerHeatSource', [thermal 'Thermal Sources/Controlled Heat Flow Rate Source']);
add(model, 'ServerMass', [thermal 'Thermal Elements/Thermal Mass'], ...
    'mass', '1', 'sp_heat_unit', 'J/(kg*K)', 'sp_heat', 'plant.server.heatCapacity', ...
    'T_specify', 'on', 'T_priority', 'High', 'T_unit', 'degC', 'T', 'plant.server.initialTemp');
add(model, 'ServerResistance', [thermal 'Thermal Elements/Thermal Resistance'], ...
    'resistance', 'plant.server.thermalResistance');
add(model, 'ServerTempSensor', [thermal 'Thermal Sensors/Temperature Sensor']);
for name = {'ServerRef', 'AmbientRef', 'ChillerRef'}
    add(model, name{1}, [thermal 'Thermal Elements/Thermal Reference']);
end

% Dry cooler: variable conductance to ambient (area 1 m^2, so h equals UA)
add(model, 'DryCoolerHeatSensor', [thermal 'Thermal Sensors/Heat Flow Rate Sensor']);
add(model, 'DryCoolerConvection', [thermal 'Thermal Elements/Convective Heat Transfer'], ...
    'thermal_type', 'foundation.enum.constant_variable.variable', 'area', '1', 'area_unit', 'm^2');
add(model, 'AmbientSource', [thermal 'Thermal Sources/Controlled Temperature Source']);

% Trim chiller: removes heat from the evaporator wall
add(model, 'ChillerHeatSource', [thermal 'Thermal Sources/Controlled Heat Flow Rate Source']);

% Loop connections
link(model, 'Pump', 'B', 'FlowSensor', 'A');
link(model, 'FlowSensor', 'B', 'ColdPlate', 'A');
link(model, 'ColdPlate', 'B', 'DryCoolerCoil', 'A');
link(model, 'DryCoolerCoil', 'B', 'ChillerEvaporator', 'A');
link(model, 'ChillerEvaporator', 'B', 'BufferTank', 'A');
link(model, 'BufferTank', 'B', 'LoopResistance', 'A');
link(model, 'LoopResistance', 'B', 'Pump', 'A');
link(model, 'ReturnSensor', 'A', 'ColdPlate', 'B');
link(model, 'SupplySensor', 'A', 'BufferTank', 'B');
link(model, 'Reservoir', 'A', 'Pump', 'A');
link(model, 'FluidSettings', 'A', 'Pump', 'A');
link(model, 'Solver', 'port', 'Pump', 'A');

% Pump drive
link(model, 'Drive', 'R', 'TorqueSensor', 'R');
link(model, 'TorqueSensor', 'C', 'Pump', 'R');
link(model, 'Drive', 'C', 'MechRef', 'W');
link(model, 'Pump', 'C', 'MechRef', 'W');

% Server side
link(model, 'ServerHeatSource', 'A', 'ServerRef', 'H');
link(model, 'ServerHeatSource', 'B', 'ServerMass', 'M');
link(model, 'ServerResistance', 'A', 'ServerMass', 'M');
link(model, 'ServerResistance', 'B', 'ColdPlate', 'H');
link(model, 'ServerTempSensor', 'A', 'ServerMass', 'M');
link(model, 'ServerTempSensor', 'B', 'ServerRef', 'H');

% Dry cooler and chiller
link(model, 'DryCoolerHeatSensor', 'A', 'DryCoolerCoil', 'H');
link(model, 'DryCoolerHeatSensor', 'B', 'DryCoolerConvection', 'A');
link(model, 'DryCoolerConvection', 'B', 'AmbientSource', 'B');
link(model, 'AmbientSource', 'A', 'AmbientRef', 'H');
link(model, 'ChillerHeatSource', 'A', 'ChillerEvaporator', 'H');
link(model, 'ChillerHeatSource', 'B', 'ChillerRef', 'H');
end

function addSignals(model)
%ADDSIGNALS Inputs, power calculations, converters and outputs.
inputNames = {'utilization', 'ambient_degC', 'pumpCommand', 'fanCommand', 'chillerCommand'};
for k = 1:numel(inputNames)
    add_block('simulink/Sources/In1', [model '/' inputNames{k}]);
end

% Measurements: converter name, source block, source port, unit
measurements = {
    'T_server_K', 'ServerTempSensor', 'T', 'K'
    'T_supply_K', 'SupplySensor', 'T', 'K'
    'T_return_K', 'ReturnSensor', 'T', 'K'
    'mdot', 'FlowSensor', 'M', 'kg/s'
    'torque', 'TorqueSensor', 'T', 'N*m'
    'Q_dry_W', 'DryCoolerHeatSensor', 'H', 'W'};
for k = 1:size(measurements, 1)
    add(model, measurements{k, 1}, 'nesl_utility/PS-Simulink Converter', ...
        'Unit', measurements{k, 4});
    link(model, measurements{k, 2}, measurements{k, 3}, measurements{k, 1}, 'input');
end

% Commands into the physical network: converter, unit, target, port
drives = {
    'heat_PS', 'W', 'ServerHeatSource', 'S'
    'speed_PS', 'rad/s', 'Drive', 'S'
    'ambient_PS', 'K', 'AmbientSource', 'S'
    'ua_PS', 'W/(m^2*K)', 'DryCoolerConvection', 'var_heat_tr_coeff'
    'chiller_PS', 'W', 'ChillerHeatSource', 'S'};
for k = 1:size(drives, 1)
    add(model, drives{k, 1}, 'nesl_utility/Simulink-PS Converter', ...
        'Unit', drives{k, 2}, 'FilteringAndDerivatives', 'filter', ...
        'SimscapeFilterOrder', '1', 'InputFilterTimeConstant', '1');
    link(model, drives{k, 1}, 'output', drives{k, 3}, drives{k, 4});
end

addFunction(model, 'ServerPower', {
    'function P_IT = ServerPower(u, T_server_K, plant)'
    '% Total server electrical power, all of which becomes heat (W).'
    's = plant.server;'
    'u = min(max(u, 0), 1);'
    'T = T_server_K - 273.15;'
    'dynamicPower = (s.peakPower - s.idlePower) * (2*u - u^s.utilizationExponent);'
    'leakage = s.leakageK2 * (exp(s.leakageK3*T) - exp(s.leakageK3*s.leakageRefTemp));'
    'P_IT = s.count * (s.idlePower + dynamicPower + leakage);'});
addFunction(model, 'PumpDrive', {
    'function omega = PumpDrive(command, plant)'
    '% Pump shaft speed (rad/s).'
    'omega = min(max(command, plant.pump.minCommand), 1) * plant.pump.maxSpeed;'});
addFunction(model, 'PumpPower', {
    'function P_pump = PumpPower(torque, omega, plant)'
    '% Pump electrical power (W).'
    'P_pump = abs(torque * omega) / plant.pump.motorEfficiency;'});
addFunction(model, 'FanModel', {
    'function [UA, P_fan] = FanModel(command, plant)'
    '% Dry cooler conductance (W/K) and fan electrical power (W).'
    'd = plant.dryCooler;'
    'c = min(max(command, 0), 1);'
    'UA = d.naturalUA + (d.nominalUA - d.naturalUA) * c^d.uaExponent;'
    'P_fan = d.maxFanPower * c^3;'});
addFunction(model, 'ChillerPower', {
    'function P_chiller = ChillerPower(Q_chiller, T_supply_K, ambient_degC, plant)'
    '% Chiller electrical power from a fraction of the Carnot COP (W).'
    'c = plant.chiller;'
    'T_evap = T_supply_K - c.evaporatorApproach;'
    'T_cond = ambient_degC + 273.15 + c.condenserApproach;'
    'lift = max(T_cond - T_evap, c.minLift);'
    'P_chiller = Q_chiller / (c.carnotFraction * T_evap / lift);'});

add_block('simulink/Math Operations/Gain', [model '/ChillerCapacity'], 'Gain', 'plant.chiller.capacity');
addFunction(model, 'ChillerLimit', {
    'function applied = ChillerLimit(command, plant)'
    '% The compressor is off or runs between its minimum load and full load.'
    'c = min(max(command, 0), 1);'
    'm = plant.chiller.minLoad;'
    'applied = c;'
    'if c < m/2'
    '    applied = 0;'
    'elseif c < m'
    '    applied = m;'
    'end'});
add_block('simulink/Continuous/Transfer Fcn', [model '/ChillerLag'], ...
    'Numerator', '1', 'Denominator', '[plant.chiller.timeConstant 1]');
add_block('simulink/Math Operations/Bias', [model '/AmbientKelvin'], 'Bias', '273.15');

% Server heat depends on load and server temperature
wire(model, 'utilization/1', 'ServerPower/1');
wire(model, 'T_server_K/1', 'ServerPower/2');
wire(model, 'ServerPower/1', 'heat_PS/1');

% Pump
wire(model, 'pumpCommand/1', 'PumpDrive/1');
wire(model, 'PumpDrive/1', 'speed_PS/1');
wire(model, 'torque/1', 'PumpPower/1');
wire(model, 'PumpDrive/1', 'PumpPower/2');

% Dry cooler
wire(model, 'fanCommand/1', 'FanModel/1');
wire(model, 'FanModel/1', 'ua_PS/1');
wire(model, 'ambient_degC/1', 'AmbientKelvin/1');
wire(model, 'AmbientKelvin/1', 'ambient_PS/1');

% Chiller
wire(model, 'chillerCommand/1', 'ChillerLimit/1');
wire(model, 'ChillerLimit/1', 'ChillerCapacity/1');
wire(model, 'ChillerCapacity/1', 'ChillerLag/1');
wire(model, 'ChillerLag/1', 'chiller_PS/1');
wire(model, 'ChillerLag/1', 'ChillerPower/1');
wire(model, 'T_supply_K/1', 'ChillerPower/2');
wire(model, 'ambient_degC/1', 'ChillerPower/3');

% Outputs: name and driving signal
outputs = {
    'T_server', 'T_server_K/1'
    'T_supply', 'T_supply_K/1'
    'T_return', 'T_return_K/1'
    'mdot', 'mdot/1'
    'P_IT', 'ServerPower/1'
    'P_pump', 'PumpPower/1'
    'P_fan', 'FanModel/2'
    'P_chiller', 'ChillerPower/1'
    'Q_dry', 'Q_dry_W/1'
    'Q_chiller', 'ChillerLag/1'};
for k = 1:size(outputs, 1)
    name = ['out_' outputs{k, 1}];
    add_block('simulink/Sinks/Out1', [model '/' name]);
    wire(model, outputs{k, 2}, [name '/1']);
end
end

function groupIntoSubsystems(model)
%GROUPINTOSUBSYSTEMS Put each piece of equipment in its own subsystem.
groups = {
    'ServerRack', {'ServerPower', 'heat_PS', 'ServerHeatSource', 'ServerRef', 'ServerMass', ...
        'ServerResistance', 'ServerTempSensor', 'T_server_K', 'ColdPlate'}
    'PumpStation', {'PumpDrive', 'speed_PS', 'Drive', 'TorqueSensor', 'MechRef', 'Pump', ...
        'torque', 'PumpPower'}
    'DryCooler', {'FanModel', 'ua_PS', 'DryCoolerConvection', 'AmbientKelvin', 'ambient_PS', ...
        'AmbientSource', 'AmbientRef', 'DryCoolerHeatSensor', 'Q_dry_W', 'DryCoolerCoil'}
    'TrimChiller', {'ChillerLimit', 'ChillerCapacity', 'ChillerLag', 'chiller_PS', ...
        'ChillerHeatSource', 'ChillerRef', 'ChillerEvaporator', 'ChillerPower'}};
for k = 1:size(groups, 1)
    handles = cellfun(@(name) get_param([model '/' name], 'Handle'), groups{k, 2});
    Simulink.BlockDiagram.createSubsystem(handles, 'Name', groups{k, 1});
end
end

function nameSignals(model)
%NAMESIGNALS Name output signals (used for logging) and subsystem ports.
outports = find_system(model, 'SearchDepth', 1, 'BlockType', 'Outport');
for k = 1:numel(outports)
    lines = get_param(outports{k}, 'LineHandles');
    signalName = extractAfter(get_param(outports{k}, 'Name'), 'out_');
    set_param(lines.Inport, 'Name', signalName);
    source = get_param(lines.Inport, 'SrcBlockHandle');
    if strcmp(get_param(source, 'BlockType'), 'SubSystem')
        port = get_param(get_param(lines.Inport, 'SrcPortHandle'), 'PortNumber');
        renamePort(source, 'Outport', port, signalName);
    end
end

subsystems = find_system(model, 'SearchDepth', 1, 'BlockType', 'SubSystem');
for k = 1:numel(subsystems)
    lines = get_param(subsystems{k}, 'LineHandles');
    for port = 1:numel(lines.Inport)
        source = get_param(lines.Inport(port), 'SrcBlockHandle');
        signalName = regexprep(get_param(source, 'Name'), '_K$', '');
        renamePort(get_param(subsystems{k}, 'Handle'), 'Inport', port, signalName);
    end
end
end

function renamePort(subsystem, blockType, port, newName)
%RENAMEPORT Rename the port block with a given number inside a subsystem.
block = find_system(subsystem, 'SearchDepth', 1, 'BlockType', blockType, ...
    'Port', num2str(port));
set_param(block, 'Name', newName);
end

function arrangeAll(model)
%ARRANGEALL Tidy every equipment subsystem and lay out the top level.
for name = {'ServerRack', 'PumpStation', 'DryCooler', 'TrimChiller'}
    Simulink.BlockDiagram.arrangeSystem([model '/' name{1}]);
end
layoutTopLevel(model);
end

function layoutTopLevel(model)
%LAYOUTTOPLEVEL Draw the top level as one water loop with straight wires.
%   Equipment stands in a row from left to right, the water returns underneath,
%   and each signal ends right next to the block it belongs to.

% The pump outlet goes on the right so that the loop reads left to right.
set_param([model '/PumpStation/Conn2'], 'Side', 'Right');

connections = removeSignalLines(model);
for name = ["PumpStation", "ServerRack", "DryCooler", "TrimChiller"]
    set_param([model '/' char(name)], 'ContentPreviewEnabled', 'off');
end

% Water loop. Each block is moved so that its inlet meets the previous outlet.
y = 320;
place(model, 'PumpStation', 320, [130 120]);
alignPort(model, 'PumpStation', 'RConn', 1, y);
chain = {'FlowSensor', 580, [40 40]; 'ServerRack', 800, [130 120]
    'DryCooler', 1190, [130 120]; 'TrimChiller', 1630, [130 140]
    'BufferTank', 1930, [100 60]; 'LoopResistance', 2160, [60 40]};
for k = 1:size(chain, 1)
    place(model, chain{k, 1}, chain{k, 2}, chain{k, 3});
    alignPort(model, chain{k, 1}, 'LConn', 1, y);
    y = portPosition(model, chain{k, 1}, 'RConn', 1);
    y = y(2);
end

% Sensors hang below the loop, their converters next to them.
place(model, 'ReturnSensor', 1010, [40 40]);
alignPort(model, 'ReturnSensor', 'LConn', 1, 410);
place(model, 'SupplySensor', 2060, [40 40]);
alignPort(model, 'SupplySensor', 'LConn', 1, 410);
converter(model, 'mdot', 'FlowSensor', 'RConn', 2, 60, 55);
converter(model, 'T_return_K', 'ReturnSensor', 'RConn', 2, 40, 30);
converter(model, 'T_supply_K', 'SupplySensor', 'RConn', 2, 40, 30);
for name = ["mdot", "T_return_K", "T_supply_K"]
    set_param([model '/' char(name)], 'ShowName', 'off');
end

% Fluid and solver settings next to the pump inlet
place(model, 'Reservoir', 180, [40 40]);
alignPort(model, 'Reservoir', 'LConn', 1, 500);
place(model, 'FluidSettings', 80, [40 40]);
alignPort(model, 'FluidSettings', 'RConn', 1, 440);
place(model, 'Solver', 80, [45 32]);
alignPort(model, 'Solver', 'RConn', 1, 380);

drawSignals(model, connections);
physical = find_system(model, 'FindAll', 'on', 'SearchDepth', 1, 'Type', 'line', ...
    'LineType', 'connection');
Simulink.BlockDiagram.routeLine(physical);
end

function connections = removeSignalLines(model)
%REMOVESIGNALLINES Delete the signal wires and remember what they connected.
connections = struct('source', {}, 'sourcePort', {}, 'target', {}, ...
    'targetPort', {}, 'name', {});
blocks = find_system(model, 'SearchDepth', 1, 'Type', 'Block');
blocks = blocks(~strcmp(blocks, model));
for k = 1:numel(blocks)
    lines = get_param(blocks{k}, 'LineHandles');
    for port = 1:numel(lines.Inport)
        line = lines.Inport(port);
        source = get_param(get_param(line, 'SrcPortHandle'), 'PortNumber');
        connections(end + 1) = struct( ...
            'source', get_param(get_param(line, 'SrcBlockHandle'), 'Name'), ...
            'sourcePort', source, 'target', get_param(blocks{k}, 'Name'), ...
            'targetPort', port, 'name', get_param(line, 'Name')); %#ok<AGROW>
    end
end
signals = find_system(model, 'FindAll', 'on', 'SearchDepth', 1, 'Type', 'line', ...
    'LineType', 'signal');
for k = 1:numel(signals)
    if ishandle(signals(k))
        delete_line(signals(k));
    end
end
end

function drawSignals(model, connections)
%DRAWSIGNALS Put inputs and outputs beside their ports and reconnect.
% Signals that go to two places are passed on by name instead of by a wire.
shared = ["ambient_degC", "T_supply_K"];
equipment = ["PumpStation", "ServerRack", "DryCooler", "TrimChiller"];
for k = 1:numel(connections)
    c = connections(k);
    target = string(c.target);
    source = string(c.source);
    if startsWith(target, "out_")
        offset = 70 + 40*ismember(source, shared);   % room for the branch
        position = portPosition(model, c.source, 'Outport', c.sourcePort);
        moveTo(model, c.target, position(1) + offset, position(2));
        handle = add_line(model, sprintf('%s/%d', c.source, c.sourcePort), [c.target '/1']);
        set_param(handle, 'Name', c.name);
    end
end
for k = 1:numel(connections)
    c = connections(k);
    target = string(c.target);
    source = string(c.source);
    if ~ismember(target, equipment)
        continue
    end
    position = portPosition(model, c.target, 'Inport', c.targetPort);
    destination = sprintf('%s/%d', c.target, c.targetPort);
    if ismember(source, shared)
        tag = char(regexprep(source, '_K$|_degC$', ''));
        from = ['From_' tag '_' char(target)];
        add_block('simulink/Signal Routing/From', [model '/' from], 'GotoTag', tag, ...
            'ShowName', 'off', 'Position', [position(1)-120 position(2)-9 position(1)-50 position(2)+9]);
        add_line(model, [from '/1'], destination);
    elseif strcmp(get_param([model '/' c.source], 'BlockType'), 'Inport')
        moveTo(model, c.source, position(1) - 110, position(2));
        add_line(model, sprintf('%s/%d', c.source, c.sourcePort), destination);
    end
end
% The Goto tags of the shared signals
for name = shared
    tag = char(regexprep(name, '_K$|_degC$', ''));
    if name == "ambient_degC"
        cooler = get_param([model '/DryCooler'], 'Position');
        moveTo(model, char(name), cooler(1) - 80, cooler(2) - 75);
    end
    position = portPosition(model, char(name), 'Outport', 1);
    goto = ['Goto_' tag];
    add_block('simulink/Signal Routing/Goto', [model '/' goto], 'GotoTag', tag, ...
        'ShowName', 'off', 'Position', ...
        [position(1)+45 position(2)+26 position(1)+115 position(2)+44]);
    add_line(model, [char(name) '/1'], [goto '/1'], 'autorouting', 'smart');
end
end

function place(model, name, left, sizes)
%PLACE Set the left edge and size of a block.
set_param([model '/' name], 'Position', [left 200 left + sizes(1) 200 + sizes(2)]);
end

function position = portPosition(model, name, type, number)
%PORTPOSITION Coordinates of a port, for example the second 'Outport' or the
%   first 'LConn' (physical port on the left) of a block.
ports = get_param([model '/' name], 'PortHandles');
position = get_param(ports.(type)(number), 'Position');
end

function alignPort(model, name, type, number, y)
%ALIGNPORT Move a block up or down so that a port is at height y.
port = portPosition(model, name, type, number);
position = get_param([model '/' name], 'Position');
set_param([model '/' name], 'Position', position + [0 1 0 1]*(y - port(2)));
end

function converter(model, name, sensor, type, number, dx, dy)
%CONVERTER Put a signal converter beside the sensor port that feeds it.
port = portPosition(model, sensor, type, number);
set_param([model '/' name], 'Position', ...
    [port(1)+dx port(2)+dy-8 port(1)+dx+20 port(2)+dy+8]);
end

function moveTo(model, name, x, y)
%MOVETO Centre an input or output port block on a point.
set_param([model '/' name], 'Position', [x y-7 x+30 y+7]);
end

function add(model, name, source, varargin)
%ADD Add a library block, matching names that contain line breaks.
persistent cache
if isempty(cache)
    cache = containers.Map();
end
library = extractBefore(source, '/');
if ~isKey(cache, library)
    blocks = find_system(library, 'LookUnderMasks', 'all', 'FollowLinks', 'on', 'Type', 'Block');
    cache(library) = blocks;
end
blocks = cache(library);
match = find(strcmp(regexprep(blocks, '\s+', ' '), source), 1);
assert(~isempty(match), 'Library block not found: %s', source);
handle = add_block(blocks{match}, [model '/' name]);
% Set one at a time: some parameters only appear after earlier ones are set.
for k = 1:2:numel(varargin)
    set_param(handle, varargin{k}, varargin{k + 1});
end
end

function addPipe(model, name, source, pipeLength, area, diameter)
%ADDPIPE Add a thermal liquid pipe with the common initial conditions.
add(model, name, source, 'length', pipeLength, 'area', area, 'Dh', diameter, ...
    'T0_unit', 'degC', 'T0', 'plant.coolant.initialTemp', ...
    'dynamic_compressibility', 'false');
end

function addFunction(model, name, codeLines)
%ADDFUNCTION Add a MATLAB Function block; "plant" is a parameter argument.
path = [model '/' name];
add_block('simulink/User-Defined Functions/MATLAB Function', path);
chart = find(sfroot, '-isa', 'Stateflow.EMChart', 'Path', path);
chart.Script = strjoin(codeLines, newline);
data = find(chart, '-isa', 'Stateflow.Data', 'Name', 'plant');
data.Scope = 'Parameter';
data.Tunable = false;
end

function link(model, fromBlock, fromPort, toBlock, toPort)
%LINK Connect two Simscape ports by name.
simscape.addConnection([model '/' fromBlock], fromPort, [model '/' toBlock], toPort, ...
    'autorouting', 'smart');
end

function handle = wire(model, fromPort, toPort)
%WIRE Connect two Simulink signal ports.
handle = add_line(model, fromPort, toPort, 'autorouting', 'smart');
end
