classdef testFaultDetection < matlab.unittest.TestCase
    %TESTFAULTDETECTION A clear fault raises the right alarm, and only that one.

    properties
        Profile
        Detector
        Healthy
    end

    methods (TestClassSetup)
        function setup(testCase)
            root = fileparts(fileparts(mfilename('fullpath')));
            testCase.applyFixture(matlab.unittest.fixtures.PathFixture( ...
                fullfile(root, 'MATLAB')));
            profiles = loadScenarios();
            testCase.Profile = profiles{1}(1:361, :);      % six hours
            results = simulatePI({testCase.Profile});
            testCase.Healthy = results{1};
            testCase.Detector = calibrateFaultDetector(results);
        end
    end

    methods (Test)
        function healthyEquipmentRaisesNoAlarm(testCase)
            alarmTime = detectFaults(testCase.Healthy, testCase.Detector);

            testCase.verifyTrue(all(isnan(alarmTime)));
        end

        function fouledDryCoolerIsFound(testCase)
            plant = plantParameters();
            plant.dryCooler.nominalUA = 0.7 * plant.dryCooler.nominalUA;
            results = simulatePI({testCase.Profile}, piParameters(), plant);

            [alarmTime, ~, names] = detectFaults(results{1}, testCase.Detector);

            testCase.verifyEqual(names(~isnan(alarmTime)), "dryCooler");
        end

        function wornPumpIsFound(testCase)
            plant = plantParameters();
            plant.pump.maxSpeed = 0.85 * plant.pump.maxSpeed;
            results = simulatePI({testCase.Profile}, piParameters(), plant);

            [alarmTime, ~, names] = detectFaults(results{1}, testCase.Detector);

            testCase.verifyTrue(~isnan(alarmTime(names == "pump")));
        end
    end
end
