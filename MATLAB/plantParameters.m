function plant = plantParameters()
%PLANTPARAMETERS Parameters of the data center cooling plant model.
%   PLANT = PLANTPARAMETERS() returns the parameter struct used by the
%   Simulink model dataCenterPlant.
%
%   Tags: [S] taken from a source listed in docs/literature.md,
%         [A] team assumption that still needs justification.

% Servers
server.count = 200;                  % [A]
server.peakPower = 720;              % W per server [S, Zapater 2013]
server.idlePower = 360;              % W per server [S, Fan 2007: about 50 % of peak]
server.utilizationExponent = 1.4;    % [S, Fan 2007]
server.leakageK2 = 0.3231;           % W [S, Zapater 2013]
server.leakageK3 = 0.04749;          % 1/degC [S, Zapater 2013]
server.leakageRefTemp = 61;          % degC [S, Zapater 2013]
server.maxTemp = 75;                 % degC [S, Zapater 2013]
server.heatCapacity = 2.7e6;         % J/K, all servers (200 x 15 kg x 900) [A]
server.thermalResistance = 2.5e-4;   % K/W, servers to cold plate, all servers [A]
server.initialTemp = 50;             % degC [A]

% Coolant loop (water)
coolant.initialTemp = 29;            % degC [A]
coolant.minSupplyTemp = 25;          % degC, above dew point [A]
coolant.maxSupplyTemp = 32;          % degC, class W32 [S]
coolant.pipeArea = 2.9e-3;           % m^2 [A]
coolant.pipeDiameter = 0.0608;       % m, consistent with pipeArea
coolant.coldPlateLength = 100;       % m, equivalent exchange length [A]
coolant.dryCoolerLength = 100;       % m, equivalent exchange length [A]
coolant.chillerLength = 60;          % m, equivalent exchange length [A]
coolant.bufferArea = 0.2;            % m^2 [A]
coolant.bufferLength = 10;           % m, so the buffer holds 2 m^3 [A]
coolant.restrictionArea = 3.9e-4;    % m^2, lumped loop pressure loss [A]

% Pump
pump.maxSpeed = 185;                 % rad/s, shaft speed at command 1 [A]
pump.refSpeedRpm = 1770;             % rpm [A]
pump.maxHead = 35;                   % m at zero flow and reference speed [A]
pump.maxFlow = 9;                    % l/s at zero head and reference speed [A]
pump.nominalHead = 25;               % m at the design point [A]
pump.nominalFlow = 4.5;              % l/s at the design point [A]
pump.nominalShaftPower = 1.47;       % kW, hydraulic power at 75 % efficiency [A]
pump.motorEfficiency = 0.9;          % [A]
pump.minCommand = 0.4;               % [A]

% Dry cooler
dryCooler.nominalUA = 20e3;          % W/K at full fan speed [A]
dryCooler.naturalUA = 500;           % W/K with fan off [A]
dryCooler.uaExponent = 0.8;          % forced convection [A]
dryCooler.maxFanPower = 5e3;         % W at full speed, cubic fan law [A]

% Trim chiller
chiller.capacity = 160e3;            % W of cooling [A]
chiller.timeConstant = 120;          % s [A]
chiller.minLoad = 0.2;               % smallest part load the compressor can run at [A]
chiller.carnotFraction = 0.52;       % of Carnot COP; gives COP 2.96 at the
                                     % AHRI 550/590 rating point, the ASHRAE
                                     % 90.1 minimum (EER 10.1) [S]
chiller.minLift = 20;                % K, smallest condensing to evaporating
                                     % difference; limits COP to about 7.8 [A]
chiller.condenserApproach = 15;      % K above ambient [A]
chiller.evaporatorApproach = 5;      % K below coolant supply [A]

plant = struct("server", server, "coolant", coolant, "pump", pump, ...
    "dryCooler", dryCooler, "chiller", chiller);
end
