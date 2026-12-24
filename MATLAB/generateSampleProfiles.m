function profiles = generateSampleProfiles(outputFolder)
%GENERATESAMPLEPROFILES Create the synthetic load and weather scenarios.
%   PROFILES = GENERATESAMPLEPROFILES() writes one CSV file per scenario to
%   data/sample and returns the profiles as a struct of tables.
%
%   PROFILES = GENERATESAMPLEPROFILES(OUTPUTFOLDER) writes to OUTPUTFOLDER.
%
%   Columns: time_s, utilization (0 to 1), ambient_degC.
%   The profiles are synthetic and deterministic; see docs/scenarios.md.

arguments
    outputFolder (1,1) string = fullfile(fileparts(mfilename("fullpath")), "..", "data", "sample")
end

time_s = (0:60:24*3600)';
hour = time_s / 3600;

% Smooth daily cycles. Load peaks at 15:00, outdoor temperature at 14:00.
loadCycle = 0.5 + 0.5*cos(2*pi*(hour - 15)/24);      % 0 to 1
weatherCycle = cos(2*pi*(hour - 14)/24);             % -1 to 1

meanAmbient = 27.5;     % degC, mean of Jakarta monthly normals
ambientSwing = 4;       % K, assumption
heatWaveOffset = 4;     % K, assumption

normalLoad = 0.30 + 0.45*loadCycle;
highLoad = 0.70 + 0.30*loadCycle;
normalAmbient = meanAmbient + ambientSwing*weatherCycle;
hotAmbient = normalAmbient + heatWaveOffset;

spikeLoad = normalLoad;
spikeLoad(hour >= 13 & hour < 14) = 1;
worstLoad = highLoad;
worstLoad(hour >= 13 & hour < 16) = 1;

profiles.s1_nominal = makeProfile(time_s, normalLoad, normalAmbient);
profiles.s2_peak_load = makeProfile(time_s, highLoad, normalAmbient);
profiles.s3_heat_wave = makeProfile(time_s, normalLoad, hotAmbient);
profiles.s4_load_spike = makeProfile(time_s, spikeLoad, normalAmbient);
profiles.s5_worst_case = makeProfile(time_s, worstLoad, hotAmbient);

if ~isfolder(outputFolder)
    mkdir(outputFolder);
end
names = fieldnames(profiles);
for k = 1:numel(names)
    writetable(profiles.(names{k}), fullfile(outputFolder, names{k} + ".csv"));
end
end

function profile = makeProfile(time_s, utilization, ambient_degC)
%MAKEPROFILE Assemble one scenario table with rounded values.
assert(all(utilization >= 0 & utilization <= 1), "Utilization must be between 0 and 1.");
utilization = round(utilization, 4);
ambient_degC = round(ambient_degC, 3);
profile = table(time_s, utilization, ambient_degC);
end
