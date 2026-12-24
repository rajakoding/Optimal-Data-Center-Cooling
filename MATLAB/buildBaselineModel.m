function modelFile = buildBaselineModel()
%BUILDBASELINEMODEL Create Simulink/baselineControl.slx.
%   MODELFILE = BUILDBASELINEMODEL() builds the closed loop made of the
%   thermostatic controller and a reference to dataCenterPlant, and saves it.
%
%   Controller: constant pump speed, and one on/off thermostat with
%   hysteresis each for the dry cooler fan and the chiller. Both thermostats
%   read the coolant supply temperature.

modelFile = buildClosedLoop('baselineControl', ...
    'plant = plantParameters(); thermostat = baselineParameters();', @addController);
end

function addController(model)
%ADDCONTROLLER Thermostat fed by the sampled supply temperature.
addThermostat([model '/Controller']);
add_block('simulink/Discrete/Unit Delay', [model '/SampledSupply'], ...
    'SampleTime', 'thermostat.sampleTime', ...
    'InitialCondition', 'plant.coolant.initialTemp + 273.15', ...
    'Position', [160 430 195 465]);
add_line(model, 'Plant/2', 'SampledSupply/1', 'autorouting', 'smart');
add_line(model, 'SampledSupply/1', 'Controller/1', 'autorouting', 'smart');
end

function addThermostat(path)
%ADDTHERMOSTAT Subsystem: supply temperature (K) to pump, fan and chiller commands.
add_block('simulink/Ports & Subsystems/Subsystem', path, 'Position', [230 140 330 280]);
Simulink.SubSystem.deleteContents(path);

add_block('simulink/Sources/In1', [path '/T_supply_K'], 'Position', [30 113 60 127]);
add_block('simulink/Math Operations/Bias', [path '/ToCelsius'], 'Bias', '-273.15', ...
    'Position', [100 105 140 135]);
add_block('simulink/Sources/Constant', [path '/PumpSpeed'], ...
    'Value', 'thermostat.pumpSpeed', 'SampleTime', 'thermostat.sampleTime', ...
    'Position', [200 30 300 60]);
addRelay([path '/FanThermostat'], 'fanSetpoint', 'fanLevel', [200 95 300 145]);
addRelay([path '/ChillerThermostat'], 'chillerSetpoint', 'chillerLevel', [200 180 300 230]);

add_line(path, 'T_supply_K/1', 'ToCelsius/1');
add_line(path, 'ToCelsius/1', 'FanThermostat/1', 'autorouting', 'smart');
add_line(path, 'ToCelsius/1', 'ChillerThermostat/1', 'autorouting', 'smart');

outputs = {'pumpCommand', 'PumpSpeed', 38; 'fanCommand', 'FanThermostat', 113; ...
    'chillerCommand', 'ChillerThermostat', 198};
for k = 1:size(outputs, 1)
    add_block('simulink/Sinks/Out1', [path '/' outputs{k, 1}], ...
        'Position', [360 outputs{k, 3} 390 outputs{k, 3} + 14]);
    add_line(path, [outputs{k, 2} '/1'], [outputs{k, 1} '/1']);
end
end

function addRelay(path, setpoint, level, position)
%ADDRELAY Thermostat with hysteresis: on above the band, off below it.
add_block('simulink/Discontinuities/Relay', path, ...
    'OnSwitchValue', ['thermostat.' setpoint ' + thermostat.hysteresis'], ...
    'OffSwitchValue', ['thermostat.' setpoint ' - thermostat.hysteresis'], ...
    'OnOutputValue', ['thermostat.' level], 'OffOutputValue', '0', ...
    'Position', position);
end
