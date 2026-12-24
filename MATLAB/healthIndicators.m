function [value, valid, names] = healthIndicators(results, plant)
%HEALTHINDICATORS One indicator per component, from measured signals.
%   [VALUE, VALID, NAMES] = HEALTHINDICATORS(RESULTS, PLANT) computes, for each
%   sample of the table RESULTS of a simulation, an indicator of the condition
%   of each component. PLANT holds the design data, not the true condition of
%   the equipment. VALUE and VALID have one column per name; VALID is false
%   where the indicator cannot be computed, for example while the chiller is
%   off.
%
%     pump      coolant mass flow at full pump command (kg/s)
%     dryCooler heat rejected per kelvin between return water and outdoor air,
%               relative to the design curve of the fan command
%     chiller   electrical power relative to the design efficiency
%     server    temperature drop from server to return water per watt (K/W)

arguments
    results table
    plant (1,1) struct = plantParameters()
end

names = ["pump", "dryCooler", "chiller", "server"];
samples = height(results);
value = ones(samples, numel(names));
valid = false(samples, numel(names));

% Pump
value(:, 1) = results.mdot;
valid(:, 1) = true;

% Dry cooler, only with enough temperature difference to measure it
difference = results.T_return - results.ambient_degC;
d = plant.dryCooler;
fan = min(max(results.fanCommand, 0), 1);
design = d.naturalUA + (d.nominalUA - d.naturalUA) * fan.^d.uaExponent;
valid(:, 2) = difference > 3 & fan > 0.2;
value(valid(:, 2), 2) = results.Q_dry(valid(:, 2)) ./ difference(valid(:, 2)) ...
    ./ design(valid(:, 2));

% Chiller, only while it runs
c = plant.chiller;
evaporator = results.T_supply + 273.15 - c.evaporatorApproach;
condenser = results.ambient_degC + 273.15 + c.condenserApproach;
lift = max(condenser - evaporator, c.minLift);
expected = results.Q_chiller .* lift ./ (c.carnotFraction * evaporator);
valid(:, 3) = results.Q_chiller > 0.15 * c.capacity;
value(valid(:, 3), 3) = results.P_chiller(valid(:, 3)) ./ expected(valid(:, 3));

% Server cooling path; the heat stored in the servers is taken out first
step = median(diff(results.time_s));
rate = [0; diff(movmean(results.T_server, [9 0]))] / step;
toCoolant = results.P_IT - plant.server.heatCapacity * rate;
value(:, 4) = (results.T_server - results.T_return) ./ toCoolant;
valid(10:end, 4) = true;
end
