function mpcSettings = mpcParameters()
%MPCPARAMETERS Settings of the model predictive controller.
%   MPCSETTINGS = MPCPARAMETERS() returns the settings used by the model
%   mpcControl.

mpcSettings.sampleTime = 300;          % s, controller update period [A]
mpcSettings.horizon = 12;              % steps, so one hour ahead [A]
mpcSettings.blocks = [1 1 2 2 3 3];    % move blocking over the horizon [A]
mpcSettings.serverMargin = 0.5;        % K kept below the server limit [A]
mpcSettings.supplyMargin = 0.5;        % K kept inside the supply limits [A]
mpcSettings.chillerRateWeight = 10;    % kWh per (command change)^2 [A]
mpcSettings.fanRateWeight = 3;         % kWh per (command change)^2 [A]
mpcSettings.maxIterations = 30;        % optimiser iterations per update [A]
mpcSettings.itFactor = 1;              % installed servers / design number
mpcSettings.extraSupplyCapacity = 0;  % kJ/K, buffer water added to the design [A]
mpcSettings.disturbanceGain = 0.3;     % model error filter, 0 to 1; 0 is off [A]
end
