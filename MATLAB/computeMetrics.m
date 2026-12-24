function metrics = computeMetrics(results, plant)
%COMPUTEMETRICS Performance metrics defined in docs/scenarios.md.
%   METRICS = COMPUTEMETRICS(RESULTS, PLANT) returns a one-row table for the
%   output of simulatePlant.

arguments
    results table
    plant (1,1) struct = plantParameters()
end

carbonIntensity = 0.68025;   % kg CO2 per kWh, Indonesia (docs/literature.md)
time = results.time_s;
energy_kWh = @(power) trapz(time, power) / 3.6e6;

outside = results.T_server > plant.server.maxTemp ...
    | results.T_supply > plant.coolant.maxSupplyTemp ...
    | results.T_supply < plant.coolant.minSupplyTemp;

maxServerTemp_degC = max(results.T_server);
minSupplyTemp_degC = min(results.T_supply);
maxSupplyTemp_degC = max(results.T_supply);
timeOutside_min = trapz(time, double(outside)) / 60;
itEnergy_kWh = energy_kWh(results.P_IT);
coolingEnergy_kWh = energy_kWh(results.P_chiller + results.P_fan + results.P_pump);
partialPUE = (itEnergy_kWh + coolingEnergy_kWh) / itEnergy_kWh;
coolingCO2_kg = coolingEnergy_kWh * carbonIntensity;
totalCO2_kg = (itEnergy_kWh + coolingEnergy_kWh) * carbonIntensity;
% Count starts from the command when there is one: the cooling output decays
% slowly after switch-off and would hide short off periods.
if ismember('chillerCommand', results.Properties.VariableNames)
    running = results.chillerCommand >= plant.chiller.minLoad/2;
else
    running = results.Q_chiller > 0.01 * plant.chiller.capacity;
end
chillerStarts = sum(diff(running) == 1);

metrics = table(maxServerTemp_degC, minSupplyTemp_degC, maxSupplyTemp_degC, ...
    timeOutside_min, itEnergy_kWh, coolingEnergy_kWh, partialPUE, ...
    coolingCO2_kg, totalCO2_kg, chillerStarts);
end
