function piSettings = piParameters()
%PIPARAMETERS Settings of the continuous PI controller (no forecast).
%   PISETTINGS = PIPARAMETERS() returns the settings used by the model
%   piControl. The tuned values come from tunePI; the search history is in
%   docs/results/pi_tuning.csv.

piSettings.sampleTime = 60;        % s, controller update period [A]
piSettings.supplySetpoint = 30.5;  % degC coolant supply (tuned)
piSettings.serverSetpoint = 74.5;  % degC server temperature (tuned)
piSettings.Kp = 0.3;               % command per K (tuned)
piSettings.Ti = 1500;              % s, integral time (tuned)
piSettings.pumpSpeed = 1;          % constant pump command (tuned)
piSettings.fanMax = 0.6;           % fan command before the chiller joins (tuned)
piSettings.minSupply = 25.5;       % degC, override that stops overcooling [A]
end
