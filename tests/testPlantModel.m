classdef testPlantModel < matlab.unittest.TestCase
    %TESTPLANTMODEL Physical sanity checks for the cooling plant model.

    properties
        Plant
    end

    methods (TestClassSetup)
        function setup(testCase)
            root = fileparts(fileparts(mfilename('fullpath')));
            testCase.applyFixture(matlab.unittest.fixtures.PathFixture(fullfile(root, 'MATLAB')));
            testCase.Plant = plantParameters();
        end
    end

    methods (Test)
        function energyBalanceAtSteadyState(testCase)
            r = testCase.steadyRun(1, 31.5, 1, 1, 0.6);
            heatOut = r.Q_dry(end) + r.Q_chiller(end);
            pumpHeat = heatOut - r.P_IT(end);
            % What leaves is the server heat plus part of the pump power.
            testCase.verifyGreaterThan(pumpHeat, 0);
            testCase.verifyLessThan(pumpHeat, r.P_pump(end));
        end

        function moreLoadMakesServersHotter(testCase)
            low = testCase.steadyRun(0.3, 27.5, 1, 1, 0.5);
            high = testCase.steadyRun(1.0, 27.5, 1, 1, 0.5);
            testCase.verifyGreaterThan(high.T_server(end), low.T_server(end));
            testCase.verifyGreaterThan(high.P_IT(end), low.P_IT(end));
        end

        function moreChillerCoolsTheSupply(testCase)
            off = testCase.steadyRun(0.8, 31.5, 1, 1, 0.3);
            on = testCase.steadyRun(0.8, 31.5, 1, 1, 0.6);
            testCase.verifyLessThan(on.T_supply(end), off.T_supply(end));
            testCase.verifyGreaterThan(on.P_chiller(end), off.P_chiller(end));
        end

        function moreFanCoolsTheSupplyInCoolAir(testCase)
            slow = testCase.steadyRun(0.5, 23.5, 1, 0.3, 0.2);
            fast = testCase.steadyRun(0.5, 23.5, 1, 1.0, 0.2);
            testCase.verifyLessThan(fast.T_supply(end), slow.T_supply(end));
        end

        function slowerPumpRaisesCoolantRise(testCase)
            fast = testCase.steadyRun(1, 27.5, 1.0, 1, 0.6);
            slow = testCase.steadyRun(1, 27.5, 0.5, 1, 0.6);
            testCase.verifyLessThan(slow.mdot(end), fast.mdot(end));
            testCase.verifyGreaterThan(slow.T_return(end) - slow.T_supply(end), ...
                fast.T_return(end) - fast.T_supply(end));
        end
    end

    methods
        function results = steadyRun(testCase, utilization, ambient, pump, fan, chiller)
            % Constant inputs for four hours.
            time_s = (0:60:4*3600)';
            profile = table(time_s, utilization*ones(size(time_s)), ambient*ones(size(time_s)), ...
                'VariableNames', {'time_s', 'utilization', 'ambient_degC'});
            results = simulatePlant(profile, ...
                struct('pump', pump, 'fan', fan, 'chiller', chiller), testCase.Plant);
        end
    end
end
