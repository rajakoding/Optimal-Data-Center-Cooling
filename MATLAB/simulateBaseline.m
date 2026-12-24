function [results, metrics] = simulateBaseline(profiles, thermostat, plant)
%SIMULATEBASELINE Run the thermostatic controller on one or more scenarios.
%   [RESULTS, METRICS] = SIMULATEBASELINE(PROFILES) simulates baselineControl
%   for each table in the cell array PROFILES (time_s, utilization,
%   ambient_degC). RESULTS is a cell array of tables and METRICS has one row
%   per profile.
%
%   SIMULATEBASELINE(PROFILES, THERMOSTAT, PLANT) uses other settings.

arguments
    profiles cell
    thermostat (1,1) struct = baselineParameters()
    plant (1,1) struct = plantParameters()
end

[results, metrics] = simulateClosedLoop('baselineControl', profiles, ...
    struct('thermostat', thermostat), plant);
end
