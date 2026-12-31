function next = mpcStateFunction(x, u, settings)
%MPCSTATEFUNCTION Discrete prediction model of the MPC, see coolingModel.
%   NEXT = MPCSTATEFUNCTION(X, U, SETTINGS) is the state one controller
%   period later. SETTINGS(6) is that period in seconds. It is covered in five
%   Runge-Kutta steps, because the fastest state reacts in about one minute.
%   SETTINGS(7) scales the number of servers, see scaleITLoad.
%   SETTINGS(8:11) is the estimated model error per period, which is added to
%   the state. See estimateDisturbance.
%   SETTINGS(12) is heat capacity added to the supply water, for a buffer tank
%   larger or smaller than the design.

stepSize = settings(6) / 5;
par = coolingModelParameters();
factor = settings(7);
par.server.count = par.server.count * factor;
par.server.heatCapacity = par.server.heatCapacity * factor;
par.serverConductance = par.serverConductance * factor;
par.supplyCapacity = par.supplyCapacity + settings(12);
next = x;
for k = 1:5
    k1 = coolingModel(next, u, par);
    k2 = coolingModel(next + stepSize/2*k1, u, par);
    k3 = coolingModel(next + stepSize/2*k2, u, par);
    k4 = coolingModel(next + stepSize*k3, u, par);
    next = next + stepSize/6*(k1 + 2*k2 + 2*k3 + k4);
end
next = next + settings(8:11);
end
