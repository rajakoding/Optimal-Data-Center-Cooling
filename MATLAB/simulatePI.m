function [results, metrics] = simulatePI(profiles, piSettings, plant)
%SIMULATEPI Run the PI controller on one or more scenarios.
%   [RESULTS, METRICS] = SIMULATEPI(PROFILES) simulates piControl for each
%   table in the cell array PROFILES. See simulateClosedLoop for the outputs.

arguments
    profiles cell
    piSettings (1,1) struct = piParameters()
    plant (1,1) struct = plantParameters()
end

[results, metrics] = simulateClosedLoop('piControl', profiles, ...
    struct('piSettings', piSettings), plant);
end
