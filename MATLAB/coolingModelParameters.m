function par = coolingModelParameters()
%COOLINGMODELPARAMETERS Parameters of the control-oriented cooling model.
%   PAR = COOLINGMODELPARAMETERS() returns the parameters of coolingModel.
%   Equipment values come from plantParameters. Values tagged [F] were fitted
%   to plant simulation data by identifyCoolingModel.

plant = plantParameters();
par.server = plant.server;
par.dryCooler = plant.dryCooler;
par.chiller = plant.chiller;
par.pumpPower = 1.622;          % kW at pump command 1 [F]
par.flowConductance = 18.47;    % kW/K, mass flow times heat capacity [F]
par.serverConductance = 4.001;  % kW/K, servers to coolant [F]
par.hotCapacity = 1100;         % kJ/K, coolant around the cold plate [F]
par.supplyCapacity = 9838;      % kJ/K, coolant in buffer and coils [F]
par.coilConductance = 18.26;    % kW/K, coolant side of the dry cooler [F]
end
