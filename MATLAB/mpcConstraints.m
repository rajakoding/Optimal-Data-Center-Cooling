function c = mpcConstraints(X, ~, e, data, weights)
%MPCCONSTRAINTS Temperature limits over the horizon, softened by e.
%   c <= 0 when the limits in weights(1:3) are kept.
%
%   The server limit starts at the third step. The commands can hardly change
%   the server temperature sooner, so an earlier limit answers tiny errors
%   with large commands and the controller oscillates.

p = data.PredictionHorizon;
serverTemp = X(4:p+1, 1);            % 3 to p steps ahead
supplyTemp = X(2:p+1, 3);            % 1 to p steps ahead
c = [serverTemp - weights(1)
    supplyTemp - weights(2)
    weights(3) - supplyTemp] - e;
end
