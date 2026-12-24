function [profiles, names] = loadScenarios()
%LOADSCENARIOS Read the five sample scenarios from data/sample.
%   [PROFILES, NAMES] = LOADSCENARIOS() returns a cell array of tables and the
%   matching scenario names.

root = fileparts(fileparts(mfilename('fullpath')));
names = ["s1_nominal", "s2_peak_load", "s3_heat_wave", "s4_load_spike", "s5_worst_case"];
profiles = arrayfun(@(s) readtable(fullfile(root, 'data', 'sample', s + ".csv")), ...
    names, 'UniformOutput', false);
end
