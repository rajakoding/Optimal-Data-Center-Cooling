function result = smokeTestSimscapeFluids()
%SMOKETESTSIMSCAPEFLUIDS Build and check a minimal closed cooling loop.
%   RESULT = SMOKETESTSIMSCAPEFLUIDS() builds a small thermal liquid loop,
%   simulates one hour, and checks that at steady state the heat rejected to
%   ambient equals the heat produced by the server.
%
%   Loop: pump -> server cold plate (pipe) -> dry cooler (pipe) -> pump
%
%   The model is rebuilt on every run and is not saved. It stays open so you
%   can inspect it. Parameter values are placeholders for this test only;
%   they are NOT the project design values.

model = 'smokeLoop';
serverHeat  = 20e3;     % W
ambientTemp = 293.15;   % K
pumpSpeed   = 125.7;    % rad/s (about 1200 rpm)

load_system({'fl_lib', 'SimscapeFluids_lib', 'nesl_utility'});
if bdIsLoaded(model)
    close_system(model, 0);
end
new_system(model);

thermal = 'fl_lib/Thermal/';
liquid  = 'fl_lib/Thermal Liquid/';
fluids  = 'SimscapeFluids_lib/Thermal Liquid/';

% Coolant loop
addBlock(model, 'Pump', [fluids 'Pumps & Motors/Fixed-Displacement Pump (TL)'], [100 200]);
addBlock(model, 'ServerPipe', [liquid 'Elements/Pipe (TL)'], [260 200], ...
    'length', '20', 'area', '1e-3', 'Dh', '0.0357');
addBlock(model, 'CoolerPipe', [liquid 'Elements/Pipe (TL)'], [420 200], ...
    'length', '40', 'area', '1e-3', 'Dh', '0.0357');
addBlock(model, 'Reservoir', [liquid 'Elements/Reservoir (TL)'], [100 320]);
addBlock(model, 'FluidSettings', [liquid 'Utilities/Thermal Liquid Settings (TL)'], [260 320]);
addBlock(model, 'Solver', 'nesl_utility/Solver Configuration', [420 320]);

% Pump drive
addBlock(model, 'PumpSpeed', 'fl_lib/Physical Signals/Sources/PS Constant', [20 80], ...
    'constant', num2str(pumpSpeed));
addBlock(model, 'Drive', 'fl_lib/Mechanical/Mechanical Sources/Ideal Angular Velocity Source', [100 80]);
addBlock(model, 'MechRef', 'fl_lib/Mechanical/Rotational Elements/Mechanical Rotational Reference', [20 140]);

% Server heat source, thermal mass and temperature sensor
addBlock(model, 'ServerHeat', [thermal 'Thermal Sources/Heat Flow Rate Source'], [200 80], ...
    'heat_flow', num2str(serverHeat));
addBlock(model, 'ServerMass', [thermal 'Thermal Elements/Thermal Mass'], [280 40], ...
    'mass', '500', 'sp_heat', '900');
addBlock(model, 'HeatRef', [thermal 'Thermal Elements/Thermal Reference'], [200 140]);
addBlock(model, 'TempSensor', [thermal 'Thermal Sensors/Temperature Sensor'], [340 80]);
addBlock(model, 'SensorRef', [thermal 'Thermal Elements/Thermal Reference'], [340 140]);

% Heat rejection to ambient, with heat flow sensor
addBlock(model, 'HeatOut', [thermal 'Thermal Sensors/Heat Flow Rate Sensor'], [500 140]);
addBlock(model, 'Ambient', [thermal 'Thermal Sources/Temperature Source'], [580 140], ...
    'temperature', num2str(ambientTemp));

% Logged outputs
addLogger(model, 'T_server', [420 80]);
addLogger(model, 'Q_out', [580 80]);

connect(model, 'PumpSpeed', 'O', 'Drive', 'S');
connect(model, 'Drive', 'R', 'Pump', 'R');
connect(model, 'Drive', 'C', 'MechRef', 'W');
connect(model, 'Pump', 'C', 'MechRef', 'W');

connect(model, 'Pump', 'B', 'ServerPipe', 'A');
connect(model, 'ServerPipe', 'B', 'CoolerPipe', 'A');
connect(model, 'CoolerPipe', 'B', 'Pump', 'A');
connect(model, 'Reservoir', 'A', 'Pump', 'A');
connect(model, 'FluidSettings', 'A', 'Pump', 'A');
connect(model, 'Solver', 'port', 'Pump', 'A');

connect(model, 'HeatRef', 'H', 'ServerHeat', 'A');
connect(model, 'ServerHeat', 'B', 'ServerPipe', 'H');
connect(model, 'ServerMass', 'M', 'ServerPipe', 'H');
connect(model, 'TempSensor', 'A', 'ServerPipe', 'H');
connect(model, 'TempSensor', 'B', 'SensorRef', 'H');
connect(model, 'TempSensor', 'T', 'T_server_ps', 'input');

connect(model, 'CoolerPipe', 'H', 'HeatOut', 'A');
connect(model, 'HeatOut', 'B', 'Ambient', 'A');
connect(model, 'HeatOut', 'H', 'Q_out_ps', 'input');

set_param(model, 'StopTime', '3600', 'Solver', 'ode23t', 'RelTol', '1e-4');
simOut = sim(model);

temperature = simOut.T_server;
heatOut = simOut.Q_out;

result.serverTempFinalC = temperature.Data(end) - 273.15;
result.heatInW = serverHeat;
result.heatOutW = heatOut.Data(end);
result.balanceErrorPercent = 100 * abs(result.heatOutW - serverHeat) / serverHeat;

fprintf('Final server temperature : %.2f degC\n', result.serverTempFinalC);
fprintf('Heat in / heat out       : %.0f W / %.0f W\n', result.heatInW, result.heatOutW);
fprintf('Energy balance error     : %.3f %%\n', result.balanceErrorPercent);

assert(all(isfinite(temperature.Data)), 'Temperature contains NaN or Inf.');
assert(temperature.Data(end) > ambientTemp, 'Server should be warmer than ambient.');
assert(result.balanceErrorPercent < 1, 'Energy balance error exceeds 1 %%.');
fprintf('PASS\n');
end

function addBlock(model, name, source, position, varargin)
%ADDBLOCK Add a library block, matching names that contain line breaks.
library = extractBefore(source, '/');
blocks = find_system(library, 'LookUnderMasks', 'all', 'FollowLinks', 'on', 'Type', 'Block');
match = find(strcmp(regexprep(blocks, '\s+', ' '), source), 1);
assert(~isempty(match), 'Library block not found: %s', source);
handle = add_block(blocks{match}, [model '/' name], ...
    'Position', [position, position + 40]);
if ~isempty(varargin)
    set_param(handle, varargin{:});
end
end

function addLogger(model, name, position)
%ADDLOGGER Add a PS-Simulink converter feeding a To Workspace block.
addBlock(model, [name '_ps'], 'nesl_utility/PS-Simulink Converter', position);
log = add_block('simulink/Sinks/To Workspace', [model '/' name], ...
    'Position', [position + [70 0], position + [130 40]]);
set_param(log, 'VariableName', name, 'SaveFormat', 'Timeseries');
add_line(model, [name '_ps/1'], [name '/1']);
end

function connect(model, fromBlock, fromPort, toBlock, toPort)
%CONNECT Connect two Simscape ports by name.
simscape.addConnection([model '/' fromBlock], fromPort, [model '/' toBlock], toPort, ...
    'autorouting', 'smart');
end
