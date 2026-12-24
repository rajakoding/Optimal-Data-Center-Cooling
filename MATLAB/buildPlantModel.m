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
%ARRANGEALL Tidy the layout of the top level and every equipment subsystem.
for name = {'ServerRack', 'PumpStation', 'DryCooler', 'TrimChiller'}
    Simulink.BlockDiagram.arrangeSystem([model '/' name{1}]);
end
Simulink.BlockDiagram.arrangeSystem(model);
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
