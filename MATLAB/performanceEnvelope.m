function envelope = performanceEnvelope(controllers)
%PERFORMANCEENVELOPE Largest IT load that stays within all limits.
%   ENVELOPE = PERFORMANCEENVELOPE() finds, for the baseline, the PI
%   controller and the MPC without and with a forecast, the largest factor on
%   the number of servers for which no temperature limit is broken. This is done for
%   peak load in normal weather (S2) and for the worst case (S5). The cooling
%   equipment and the controller settings are not changed; the MPC is told the
%   number of servers. The first hour is not counted: the run starts from an
%   assumed state, and a short overshoot while it settles says nothing about
%   capacity. The search takes over an hour.
%
%   ENVELOPE = PERFORMANCEENVELOPE(CONTROLLERS) runs only the named ones.
%   Results are saved to docs/results/envelope_<name>.csv.

arguments
    controllers (1,:) string = ["baseline", "pi", "mpc_no_forecast", "mpc_forecast"]
end

root = fileparts(fileparts(mfilename('fullpath')));
[profiles, scenarios] = loadScenarios();
planned = profiles([1 2 3 1 2]);
cases = [2 5];
resolution = 0.025;
design = plantParameters();
designPeak_kW = design.server.count * design.server.peakPower / 1000;

envelope = table();
for name = controllers
    for k = cases
        % Bisection between a factor that passes and one that fails
        passes = @(factor) isWithinLimits(name, profiles(k), planned(k), factor);
        low = 0.7;
        high = 1.9;
        if ~passes(low)
            low = NaN;
        elseif passes(high)
            low = high;
        else
            while high - low > resolution
                middle = (low + high) / 2;
                if passes(middle)
                    low = middle;
                else
                    high = middle;
                end
            end
        end
        itPeak_kW = low * designPeak_kW;
        envelope = [envelope; table(name, scenarios(k), low, itPeak_kW, ...
            'VariableNames', {'controller', 'scenario', 'maxITFactor', 'maxITPeak_kW'})]; %#ok<AGROW>
        fprintf('%s, %s: %.3f\n', name, scenarios(k), low);
    end
    writetable(envelope(envelope.controller == name, :), ...
        fullfile(root, 'docs', 'results', "envelope_" + name + ".csv"));
end
end

function ok = isWithinLimits(name, profile, planned, factor)
%ISWITHINLIMITS True when no limit is broken at this IT load factor.
plant = scaleITLoad(plantParameters(), factor);
results = runController(name, profile, planned, plant, factor);
settled = results{1}.time_s >= results{1}.time_s(1) + 3600;
metrics = computeMetrics(results{1}(settled, :), plant);
ok = metrics.timeOutside_min == 0;
end
