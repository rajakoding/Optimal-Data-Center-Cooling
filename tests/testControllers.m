classdef testControllers < matlab.unittest.TestCase
    %TESTCONTROLLERS Checks for the PI controller, the MPC and its model.

    properties
        Profiles
    end

    methods (TestClassSetup)
        function setup(testCase)
            root = fileparts(fileparts(mfilename('fullpath')));
            testCase.applyFixture(matlab.unittest.fixtures.PathFixture( ...
                fullfile(root, 'MATLAB')));
            testCase.Profiles = loadScenarios();
        end
    end

    methods (Test)
        function chillerKeepsMinimumLoad(testCase)
            plant = plantParameters();
            profile = testCase.Profiles{1}(1:31, :);
            off = simulatePlant(profile, struct('pump', 1, 'fan', 1, 'chiller', 0.05), plant);
            low = simulatePlant(profile, struct('pump', 1, 'fan', 1, 'chiller', 0.15), plant);

            testCase.verifyEqual(off.Q_chiller(end), 0, 'AbsTol', 1);
            testCase.verifyEqual(low.Q_chiller(end), ...
                plant.chiller.minLoad * plant.chiller.capacity, 'RelTol', 0.01);
        end

        function piStaysWithinLimits(testCase)
            [~, metrics] = simulatePI(testCase.Profiles([1 5]));

            testCase.verifyEqual(metrics.timeOutside_min, [0; 0]);
        end

        function modelPredictsOneHourAhead(testCase)
            data = simulateBaseline(testCase.Profiles(2));
            data = data{1};
            [~, ~, settings] = createMPC();
            perStep = settings(6) / 60;              % samples per model step
            worst = 0;
            for first = 61:60:(height(data) - 60)    % skip the start-up hour
                x = [data.T_server(first); data.T_return(first); ...
                    data.T_supply(first); data.Q_chiller(first)/1000];
                for k = 0:11
                    rows = first + k*perStep + (0:perStep-1);
                    u = [mean(data.fanCommand(rows)); mean(data.chillerCommand(rows)); ...
                        mean(data.utilization(rows)); mean(data.ambient_degC(rows))];
                    x = mpcStateFunction(x, u, settings);
                end
                worst = max(worst, abs(x(1) - data.T_server(first + 12*perStep)));
            end

            testCase.verifyLessThan(worst, 1);
        end

        function previewStartsFromMeasurement(testCase)
            profile = testCase.Profiles{4};
            planned = testCase.Profiles{1};
            held = makePreview(profile, planned, "none", 12, 300);
            forecast = makePreview(profile, planned, "forecast", 12, 300);
            noon = find(held.Time == 12*3600);

            testCase.verifyEqual(held.Data(:, :, noon), ...
                repmat(held.Data(1, :, noon), 13, 1));
            testCase.verifyEqual(forecast.Data(1, :, noon), held.Data(1, :, noon));
            % The unplanned spike at 13:00 is not in the forecast made at noon,
            testCase.verifyLessThan(forecast.Data(end, 1, noon), 0.9);
            % but once it is measured it is assumed to continue.
            during = find(held.Time == 13.25*3600);
            testCase.verifyGreaterThan(min(forecast.Data(:, 1, during)), 0.9);
        end

        function moreServersKeepTheThermalTimeConstant(testCase)
            design = plantParameters();
            larger = scaleITLoad(design, 1.5);

            testCase.verifyEqual(larger.server.count, 1.5*design.server.count);
            testCase.verifyEqual( ...
                larger.server.heatCapacity*larger.server.thermalResistance, ...
                design.server.heatCapacity*design.server.thermalResistance, 'RelTol', 1e-12);
        end

        function modelErrorEstimateFollowsTheMismatch(testCase)
            plant = plantParameters();
            [~, ~, weights] = createMPC();
            preview = repmat([0.5 28], 13, 1);
            move = [0.5; 0.3];
            start = [68; 33; 30; 40];
            predicted = mpcStateFunction(start, [move; 0.5; 28], weights);

            clear estimateDisturbance
            estimateDisturbance(start, move, preview, weights, 0.5, plant);
            matched = estimateDisturbance(predicted, move, preview, weights, 0.5, plant);
            testCase.verifyEqual(matched(8:11), zeros(4, 1), 'AbsTol', 1e-9);

            clear estimateDisturbance
            estimateDisturbance(start, move, preview, weights, 0.5, plant);
            hotter = estimateDisturbance(predicted + [1; 0; 0; 0], move, preview, ...
                weights, 0.5, plant);
            testCase.verifyEqual(hotter(8), 0.5, 'AbsTol', 1e-9);
            testCase.verifyEqual(hotter(1:7), weights(1:7));
            clear estimateDisturbance
        end

        function mpcStaysWithinLimits(testCase)
            [results, metrics] = simulateMPC({testCase.Profiles{1}(1:181, :)});

            testCase.verifyEqual(metrics.timeOutside_min, 0);
            command = results{1}.chillerCommand;
            testCase.verifyTrue(all(command == 0 | command >= 0.2 - 1e-9));
        end
    end
end
