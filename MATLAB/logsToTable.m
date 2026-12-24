function results = logsToTable(profile, logged)
%LOGSTOTABLE Resample logged model outputs onto the profile time points.
%   RESULTS = LOGSTOTABLE(PROFILE, LOGGED) returns PROFILE extended with one
%   column per signal in the dataset LOGGED. Temperatures are converted from
%   kelvin to degC.

time = profile.time_s;
results = profile(:, {'time_s', 'utilization', 'ambient_degC'});
for k = 1:logged.numElements
    signal = logged{k};
    % Keep the last sample where a signal has several at one instant.
    [sampleTime, last] = unique(signal.Values.Time, 'last');
    values = double(squeeze(signal.Values.Data));
    method = 'linear';
    if endsWith(signal.Name, 'Command')
        method = 'previous';   % commands are held between controller updates
    end
    results.(signal.Name) = interp1(sampleTime, values(last), time, method);
end
for name = ["T_server", "T_supply", "T_return"]
    results.(name) = results.(name) - 273.15;
end
end
