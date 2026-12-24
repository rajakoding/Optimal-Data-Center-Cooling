function thermostat = baselineParameters()
%BASELINEPARAMETERS Settings of the baseline thermostatic controller.
%   THERMOSTAT = BASELINEPARAMETERS() returns the settings used by the model
%   baselineControl. The values come from tuneBaseline; the search history is
%   in docs/results/baseline_tuning.csv.

thermostat.sampleTime = 60;          % s, controller update period [A]
thermostat.hysteresis = 1;           % K, half width of each switching band (tuned)
thermostat.pumpSpeed = 1;            % constant pump command (tuned)
thermostat.fanSetpoint = 26;         % degC coolant supply (tuned)
thermostat.fanLevel = 1;             % fan command when on (tuned)
thermostat.chillerSetpoint = 29;     % degC coolant supply (tuned)
thermostat.chillerLevel = 0.8;       % chiller command when on (tuned)
end
