function [controller, paramsBus, weights] = createMPC(mpcSettings)
%CREATEMPC Nonlinear MPC object for the cooling plant.
%   [CONTROLLER, PARAMSBUS, WEIGHTS] = CREATEMPC(MPCSETTINGS) returns the
%   nlmpc object, the bus definition of its parameter input and the value of
%   that parameter:
%   [server limit; max supply; min supply; chiller rate weight;
%    fan rate weight; sample time; IT factor; model error (4 states)]
%   followed by the extra heat capacity of the supply water.
%   The model error starts at zero and is estimated while the loop runs, see
%   estimateDisturbance.
%
%   States are those of coolingModel. Manipulated variables are the fan and
%   chiller commands. Utilization and outdoor temperature are measured
%   disturbances, with preview over the horizon.

arguments
    mpcSettings (1,1) struct = mpcParameters()
end

plant = plantParameters();
weights = [
    plant.server.maxTemp - mpcSettings.serverMargin
    plant.coolant.maxSupplyTemp - mpcSettings.supplyMargin
    plant.coolant.minSupplyTemp + mpcSettings.supplyMargin
    mpcSettings.chillerRateWeight
    mpcSettings.fanRateWeight
    mpcSettings.sampleTime
    mpcSettings.itFactor
    zeros(4, 1)
    mpcSettings.extraSupplyCapacity];

% The economic cost does not use outputs, so the default output equals the state.
previous = warning('off', 'all');
restore = onCleanup(@() warning(previous));
controller = nlmpc(4, 4, 'MV', [1 2], 'MD', [3 4]);
controller.Ts = mpcSettings.sampleTime;
controller.PredictionHorizon = mpcSettings.horizon;
controller.ControlHorizon = mpcSettings.blocks;
controller.Model.StateFcn = 'mpcStateFunction';
controller.Model.IsContinuousTime = false;
controller.Model.NumberOfParameters = 1;
controller.Optimization.CustomCostFcn = 'mpcCost';
controller.Optimization.ReplaceStandardCost = true;
controller.Optimization.CustomIneqConFcn = 'mpcConstraints';
controller.Optimization.SolverOptions.MaxIterations = mpcSettings.maxIterations;
controller.Optimization.UseSuboptimalSolution = true;
for k = 1:2
    controller.ManipulatedVariables(k).Min = 0;
    controller.ManipulatedVariables(k).Max = 1;
end
for k = 1:3
    controller.States(k).ScaleFactor = 10;
end
controller.States(4).ScaleFactor = 100;

element = Simulink.BusElement;
element.Name = 'p1';
element.Dimensions = [numel(weights) 1];
paramsBus = Simulink.Bus;
paramsBus.Elements = element;
end
