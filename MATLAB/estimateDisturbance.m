function parameters = estimateDisturbance(x, lastMove, preview, weights, gain, plant) %#codegen
%ESTIMATEDISTURBANCE Model error of the MPC, estimated from the last period.
%   PARAMETERS = ESTIMATEDISTURBANCE(X, LASTMOVE, PREVIEW, WEIGHTS, GAIN,
%   PLANT) predicts the present state from the previous one with the model of
%   the MPC, compares it with the measured state X and filters the difference
%   with GAIN. PARAMETERS is WEIGHTS with that estimate in elements 8 to 11,
%   which mpcStateFunction adds to every predicted step. This removes the
%   steady offset that a wrong model would otherwise cause.
%
%   LASTMOVE holds the fan and chiller commands of the previous period and
%   PREVIEW the disturbance preview, whose first row is measured now. Call
%   once per controller period. The function keeps its own memory.

persistent estimate previousState previousMeasured

measured = [preview(1, 1); preview(1, 2)];
if isempty(estimate)
    % Code generation needs every persistent variable set on the first call.
    estimate = zeros(4, 1);
    previousState = x(:);
    previousMeasured = measured;
else
    chiller = min(max(lastMove(2), 0), 1);
    if chiller < plant.chiller.minLoad/2
        chiller = 0;
    elseif chiller < plant.chiller.minLoad
        chiller = plant.chiller.minLoad;
    end
    nominal = weights;
    nominal(8:11) = 0;
    predicted = mpcStateFunction(previousState, ...
        [lastMove(1); chiller; previousMeasured], nominal);
    residual = x(:) - predicted;
    % Temperatures only; the limit keeps a single odd sample from dominating.
    bounded = max(min(residual(1:3), 3), -3);
    estimate(1:3) = (1 - gain)*estimate(1:3) + gain*bounded;
end
previousState = x(:);
previousMeasured = measured;
parameters = weights;
parameters(8:11) = estimate;
end
