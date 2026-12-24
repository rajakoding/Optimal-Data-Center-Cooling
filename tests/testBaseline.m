classdef testBaseline < matlab.unittest.TestCase
    %TESTBASELINE Checks for the thermostatic baseline controller.

    properties (TestParameter)
        scenario = {'s1_nominal', 's5_worst_case'};
    end

    properties
        Root
    end

    methods (TestClassSetup)
        function setup(testCase)
            testCase.Root = fileparts(fileparts(mfilename('fullpath')));
            testCase.applyFixture(matlab.unittest.fixtures.PathFixture( ...
                fullfile(testCase.Root, 'MATLAB')));
        end
    end

    methods (Test)
        function staysWithinLimits(testCase, scenario)
            profile = readtable(fullfile(testCase.Root, 'data', 'sample', [scenario '.csv']));
            [results, metrics] = simulateBaseline({profile});

            testCase.verifyEqual(metrics.timeOutside_min, 0);
            testCase.verifyLessThanOrEqual(metrics.chillerStarts, 48);
            % The chiller only ever runs at zero or at its tuned stage.
            thermostat = baselineParameters();
            testCase.verifyTrue(all(ismember(results{1}.chillerCommand, ...
                [0 thermostat.chillerLevel])));
        end
    end
end
