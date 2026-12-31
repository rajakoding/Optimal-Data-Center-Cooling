function results = tankStudy(volumes_m3, chosen)
%TANKSTUDY Does a larger buffer tank make the forecast worth more?
%   RESULTS = TANKSTUDY() runs the MPC without and with a forecast on all five
%   scenarios for buffer tanks of 2, 5 and 10 m^3. The plant and the
%   prediction model of the MPC both get the new volume.
%
%   RESULTS = TANKSTUDY(VOLUMES_M3, CHOSEN) runs other volumes or only the
%   scenarios with the indices CHOSEN.
%
%   Run buildMPCModel once before the first use. The first hour of each run is
%   not counted, because the run starts from an assumed state. A tank that
%   ends the day warmer has borrowed cold, so compare finalSupply_degC too.
%   Results are saved to docs/results/tank_study.csv and .png.

arguments
    volumes_m3 (1,:) double {mustBePositive} = [2 5 10]
    chosen (1,:) double {mustBeMember(chosen, 1:5)} = 1:5
end

root = fileparts(fileparts(mfilename('fullpath')));
folder = fullfile(root, 'docs', 'results');
[profiles, names] = loadScenarios();
planned = profiles([1 2 3 1 2]);
design = plantParameters();
designVolume = design.coolant.bufferArea * design.coolant.bufferLength;
waterCapacity = 4180;   % kJ/K per m^3 of water
modes = ["none", "forecast"];

results = table();
for volume = volumes_m3
    plant = design;
    plant.coolant.bufferLength = volume / plant.coolant.bufferArea;
    settings = mpcParameters();
    settings.extraSupplyCapacity = waterCapacity * (volume - designVolume);
    for mode = modes
        fprintf('Tank %g m^3, %s...\n', volume, mode);
        runs = simulateMPC(profiles(chosen), planned(chosen), mode, settings, plant);
        for k = 1:numel(chosen)
            run = runs{k};
            settled = run.time_s >= run.time_s(1) + 3600;
            metrics = computeMetrics(run(settled, :), plant);
            results = [results; table(volume, mode, names(chosen(k)), ...
                metrics.coolingEnergy_kWh, metrics.timeOutside_min, ...
                run.T_supply(end), 'VariableNames', {'volume_m3', 'forecast', ...
                'scenario', 'coolingEnergy_kWh', 'timeOutside_min', ...
                'finalSupply_degC'})]; %#ok<AGROW>
        end
        writetable(results, fullfile(folder, 'tank_study.csv'));
    end
end

energy = zeros(numel(volumes_m3), numel(modes));
for v = 1:numel(volumes_m3)
    for m = 1:numel(modes)
        rows = results.volume_m3 == volumes_m3(v) & results.forecast == modes(m);
        energy(v, m) = sum(results.coolingEnergy_kWh(rows));
    end
end
saving = 100 * (energy(:, 1) - energy(:, 2)) ./ energy(:, 1);
disp(table(volumes_m3', energy(:, 1), energy(:, 2), saving, 'VariableNames', ...
    {'volume_m3', 'noForecast_kWh', 'forecast_kWh', 'saving_percent'}));

figureHandle = figure('Position', [100 100 700 420]);
bar(categorical(string(volumes_m3), string(volumes_m3)), energy);
xlabel('Buffer tank volume (m^3)');
ylabel('Cooling energy, all chosen days (kWh)');
legend('MPC, no forecast', 'MPC, forecast', 'Location', 'southoutside');
grid on;
exportgraphics(figureHandle, fullfile(folder, 'tank_study.png'), 'Resolution', 130);
end
