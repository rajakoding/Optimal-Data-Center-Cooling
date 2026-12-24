function preview = makePreview(profile, planned, mode, horizon, sampleTime, seed)
%MAKEPREVIEW Disturbance preview that the MPC receives at each update.
%   PREVIEW = MAKEPREVIEW(PROFILE, PLANNED, MODE, HORIZON, SAMPLETIME, SEED)
%   returns a timeseries named forecast. Each sample is a (HORIZON+1)-by-2
%   matrix of [utilization, outdoor temperature]. The first row is always the
%   present measured value. The other rows depend on MODE:
%     "none"     - the present value is held, so no forecast is used
%     "forecast" - the load that was planned (PLANNED, without unexpected
%                  spikes) with a 5 % error, and the weather with a 1 K
%                  error. The difference between the measurement and the
%                  forecast for the present moment is added to the whole
%                  horizon, so an unplanned spike is assumed to continue.
%     "perfect"  - the true future values (upper bound, not realistic)
%   SEED sets the phase of the forecast errors.

arguments
    profile table
    planned table
    mode (1,1) string {mustBeMember(mode, ["none", "forecast", "perfect"])}
    horizon (1,1) double
    sampleTime (1,1) double
    seed (1,1) double = 1
end

time = (profile.time_s(1):sampleTime:profile.time_s(end))';
lastTime = profile.time_s(end);
data = zeros(horizon + 1, 2, numel(time));
at = @(table, name, when) interp1(table.time_s, table.(name), min(when, lastTime), 'previous');

for k = 1:numel(time)
    future = time(k) + (0:horizon)' * sampleTime;
    switch mode
        case "none"
            load = repmat(at(profile, 'utilization', time(k)), horizon + 1, 1);
            ambient = repmat(at(profile, 'ambient_degC', time(k)), horizon + 1, 1);
        case "forecast"
            loadError = 0.05 * sin(2*pi*future/(6*3600) + seed);
            weatherError = 1.0 * sin(2*pi*future/(12*3600) + 2*seed);
            load = at(planned, 'utilization', future) .* (1 + loadError);
            ambient = at(profile, 'ambient_degC', future) + weatherError;
            % Correct the forecast with what is measured now.
            load = load + (at(profile, 'utilization', time(k)) - load(1));
            ambient = ambient + (at(profile, 'ambient_degC', time(k)) - ambient(1));
        case "perfect"
            load = at(profile, 'utilization', future);
            ambient = at(profile, 'ambient_degC', future);
    end
    load(1) = at(profile, 'utilization', time(k));
    ambient(1) = at(profile, 'ambient_degC', time(k));
    data(:, :, k) = [min(max(load, 0), 1), ambient];
end
preview = timeseries(data, time, 'Name', 'forecast');
end
