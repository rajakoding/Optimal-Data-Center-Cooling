function dxdt = coolingModel(x, u, par)
%COOLINGMODEL Control-oriented model of the cooling plant, pump at command 1.
%   DXDT = COOLINGMODEL(X, U) returns the state derivatives.
%     X = [server temperature; cold plate outlet temperature;
%          coolant supply temperature; chiller cooling]      (degC, degC, degC, kW)
%     U = [fan command; chiller command; utilization; outdoor temperature]
%
%   X and U may have several columns, one per operating point.
%
%   DXDT = COOLINGMODEL(X, U, PAR) uses other parameters.

if nargin < 3
    par = coolingModelParameters();
end
serverTemp = x(1, :);
hotTemp = x(2, :);
supplyTemp = x(3, :);
chillerHeat = x(4, :);
fan = max(u(1, :), 0);        % no upper clipping: the optimiser needs the
chiller = max(u(2, :), 0);    % slope at the upper limit
load = min(max(u(3, :), 0), 1);
ambient = u(4, :);

s = par.server;
dynamicPower = (s.peakPower - s.idlePower) * (2*load - load.^s.utilizationExponent);
leakage = s.leakageK2 * (exp(s.leakageK3*serverTemp) - exp(s.leakageK3*s.leakageRefTemp));
serverPower = s.count * (s.idlePower + dynamicPower + leakage) / 1000;   % kW

d = par.dryCooler;
airConductance = (d.naturalUA + (d.nominalUA - d.naturalUA) * fan.^d.uaExponent) / 1000;
conductance = 1 ./ (1./airConductance + 1/par.coilConductance);

serverHeat = par.serverConductance * (serverTemp - hotTemp);
dryHeat = conductance .* (hotTemp - ambient);   % negative when outdoors is hotter
flow = par.flowConductance;

dxdt = [
    (serverPower - serverHeat) / (s.heatCapacity / 1000)
    (flow*(supplyTemp - hotTemp) + serverHeat) / par.hotCapacity
    (flow*(hotTemp - supplyTemp) - dryHeat - chillerHeat) / par.supplyCapacity
    (par.chiller.capacity/1000 * chiller - chillerHeat) / par.chiller.timeConstant];
end
