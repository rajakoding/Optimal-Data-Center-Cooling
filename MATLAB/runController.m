function [results, metrics, label] = runController(name, profiles, planned, plant, itFactor)
%RUNCONTROLLER Simulate one controller, chosen by name.
%   [RESULTS, METRICS, LABEL] = RUNCONTROLLER(NAME, PROFILES, PLANNED) runs
%   NAME ("baseline", "pi", "mpc_no_forecast", "mpc_forecast" or
%   "mpc_perfect") on each profile. PLANNED holds the planned load of each
%   profile, which only the MPC with a forecast uses.
%
%   RUNCONTROLLER(..., PLANT) simulates another plant. The settings of the
%   controllers and the prediction model of the MPC stay the same.
%
%   RUNCONTROLLER(..., PLANT, ITFACTOR) also tells the MPC that the number of
%   servers is ITFACTOR times the design value, as an operator would.

arguments
    name (1,1) string {mustBeMember(name, ["baseline", "pi", "mpc_no_forecast", ...
        "mpc_forecast", "mpc_perfect"])}
    profiles cell
    planned cell
    plant (1,1) struct = plantParameters()
    itFactor (1,1) double = 1
end

switch name
    case "baseline"
        [results, metrics] = simulateBaseline(profiles, baselineParameters(), plant);
        label = "Thermostatic baseline";
    case "pi"
        [results, metrics] = simulatePI(profiles, piParameters(), plant);
        label = "PI without forecast";
    otherwise
        modes = dictionary(["mpc_no_forecast", "mpc_forecast", "mpc_perfect"], ...
            ["none", "forecast", "perfect"]);
        labels = dictionary(["mpc_no_forecast", "mpc_forecast", "mpc_perfect"], ...
            ["MPC without forecast", "MPC with forecast", "MPC with perfect forecast"]);
        settings = mpcParameters();
        settings.itFactor = itFactor;
        [results, metrics] = simulateMPC(profiles, planned, modes(name), settings, plant);
        label = labels(name);
end
end
