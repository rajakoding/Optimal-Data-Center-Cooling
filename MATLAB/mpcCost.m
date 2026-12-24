function cost = mpcCost(X, U, e, data, weights)
%MPCCOST Economic cost: electricity over the horizon that control can change.
%   Fan, chiller and server leakage energy in kWh, plus a penalty on command
%   changes (compressor wear) and on constraint violation e. Pump power is
%   constant and left out.

par = coolingModelParameters();
p = data.PredictionHorizon;
serverTemp = X(2:p+1, 1);
supplyTemp = X(2:p+1, 3);
chillerHeat = max(X(2:p+1, 4), 0);          % kW
fan = U(1:p, 1);
ambient = U(1:p, 4);

c = par.chiller;
evaporator = supplyTemp + 273.15 - c.evaporatorApproach;
condenser = ambient + 273.15 + c.condenserApproach;
lift = max(condenser - evaporator, c.minLift);
chillerPower = chillerHeat .* lift ./ (c.carnotFraction * evaporator);
fanPower = par.dryCooler.maxFanPower/1000 * fan.^3;
leakagePower = weights(7) * par.server.count * par.server.leakageK2 ...
    * exp(par.server.leakageK3 * serverTemp) / 1000;

energy = sum(chillerPower + fanPower + leakagePower) * data.Ts / 3600;

moves = diff([data.LastMV(:)'; U(1:p, 1:2)], 1, 1);
wear = weights(5) * sum(moves(:, 1).^2) + weights(4) * sum(moves(:, 2).^2);

cost = energy + wear + 100*e + 100*e^2;
end
