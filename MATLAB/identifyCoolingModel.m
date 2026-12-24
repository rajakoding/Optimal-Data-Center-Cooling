function [par, errors] = identifyCoolingModel()
%IDENTIFYCOOLINGMODEL Fit coolingModel to the plant and validate it.
%   [PAR, ERRORS] = IDENTIFYCOOLINGMODEL() simulates the plant with random
%   fan, chiller and load steps, fits the unknown parameters, and measures
%   the one hour ahead prediction error on two other data sets: the baseline
%   controller on scenarios S2 and S5. ERRORS is saved to
%   docs/results/model_validation.csv.
%
%   The fitted values are printed. Copy them into coolingModelParameters.

root = fileparts(fileparts(mfilename('fullpath')));
plant = plantParameters();

% Fitting data: 48 h of random steps, held for 20 minutes
stream = RandStream('mt19937ar', 'Seed', 7);
time = (0:60:48*3600)';
held = floor(time / 1200) + 1;
steps = max(held);
utilization = 0.2 + 0.8*rand(stream, steps, 1);
fan = rand(stream, steps, 1);
chiller = (rand(stream, steps, 1) < 0.7) .* (0.2 + 0.8*rand(stream, steps, 1));
ambient = 29.5 + 4*sin(2*pi*(time/3600 - 8)/24);
profile = table(time, utilization(held), ambient, ...
    'VariableNames', {'time_s', 'utilization', 'ambient_degC'});
commands = struct('pump', 1, 'fan', fan(held), 'chiller', chiller(held));
fitData = simulatePlant(profile, commands, plant);
fitData.fanCommand = commands.fan;
fitData.chillerCommand = commands.chiller;

par = coolingModelParameters();
par.pumpPower = mean(fitData.P_pump) / 1000;
par.flowConductance = mean(fitData.mdot) * 4.18;   % kW/K for water

names = {'serverConductance', 'hotCapacity', 'supplyCapacity', 'coilConductance'};
start = log([3 1500 9000 40]);
options = optimoptions('lsqnonlin', 'Display', 'off');
theta = lsqnonlin(@(theta) predictionError(theta, names, par, fitData), ...
    start, [], [], options);
for k = 1:numel(names)
    par.(names{k}) = exp(theta(k));
end
for name = [{'pumpPower', 'flowConductance'}, names]
    fprintf('par.%s = %.4g;\n', name{1}, par.(name{1}));
end

% Validation on data that was not used for fitting
[profiles, scenarioNames] = loadScenarios();
chosen = [2 5];
results = simulateBaseline(profiles(chosen));
dataSets = [{fitData}; results];
dataNames = ["fit (random steps)"; scenarioNames(chosen)'];
errors = table();
for k = 1:numel(dataSets)
    [~, difference] = predictionError(theta, names, par, dataSets{k});
    rmse = sqrt(mean(difference.^2, 2));
    errors = [errors; table(dataNames(k), rmse(1), rmse(2), rmse(3), ...
        max(abs(difference(1, :))), max(abs(difference(3, :))), ...
        'VariableNames', {'data', 'serverRmse_K', 'returnRmse_K', 'supplyRmse_K', ...
        'serverMaxError_K', 'supplyMaxError_K'})]; %#ok<AGROW>
end
writetable(errors, fullfile(root, 'docs', 'results', 'model_validation.csv'));
disp(errors);
end

function [residual, difference] = predictionError(theta, names, par, data)
%PREDICTIONERROR Errors of one hour predictions started from measurements.
for k = 1:numel(names)
    par.(names{k}) = exp(theta(k));
end
stepSize = 60;
horizon = 60;                                   % steps, one hour
starts = 1:horizon:(height(data) - horizon);
measured = [data.T_server, data.T_return, data.T_supply]';
inputs = [data.fanCommand, data.chillerCommand, data.utilization, data.ambient_degC]';

x = [measured(:, starts); data.Q_chiller(starts)'/1000];
difference = zeros(3, numel(starts), horizon);
for step = 1:horizon
    u = inputs(:, starts + step - 1);           % held over the step
    k1 = coolingModel(x, u, par);
    k2 = coolingModel(x + stepSize/2*k1, u, par);
    k3 = coolingModel(x + stepSize/2*k2, u, par);
    k4 = coolingModel(x + stepSize*k3, u, par);
    x = x + stepSize/6*(k1 + 2*k2 + 2*k3 + k4);
    difference(:, :, step) = x(1:3, :) - measured(:, starts + step);
end
difference = reshape(difference, 3, []);
residual = difference(:);
end
