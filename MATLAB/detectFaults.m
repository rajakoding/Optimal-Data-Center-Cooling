function [alarmTime_h, deviation, names] = detectFaults(results, detector, plant)
%DETECTFAULTS Watch the condition of each component during one run.
%   [ALARMTIME_H, DEVIATION, NAMES] = DETECTFAULTS(RESULTS, DETECTOR) compares
%   the health indicators of RESULTS with the healthy values in DETECTOR, from
%   calibrateFaultDetector. DEVIATION is the filtered relative difference of
%   each component over time. ALARMTIME_H is the time in hours at which the
%   size of a deviation first exceeds its threshold, NaN if it never does.
%
%   The filter averages over about one hour of valid samples, and no alarm is
%   raised before one hour of valid samples has been seen.

arguments
    results table
    detector (1,1) struct
    plant (1,1) struct = plantParameters()
end

[value, valid, names] = healthIndicators(results, plant);
gain = 1/60;                 % per one minute sample
warmup = 60;                 % valid samples
deviation = nan(height(results), numel(names));
alarmTime_h = nan(1, numel(names));

for k = 1:numel(names)
    filtered = 0;
    count = 0;
    for n = 1:height(results)
        if valid(n, k)
            count = count + 1;
            residual = value(n, k) / detector.reference(k) - 1;
            % A plain average at first, then an exponential one.
            filtered = filtered + max(gain, 1/count) * (residual - filtered);
        end
        if count >= warmup
            deviation(n, k) = filtered;
            if isnan(alarmTime_h(k)) && abs(filtered) > detector.threshold(k)
                alarmTime_h(k) = (results.time_s(n) - results.time_s(1)) / 3600;
            end
        end
    end
end
end
