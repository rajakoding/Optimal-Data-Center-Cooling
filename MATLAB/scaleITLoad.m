function plant = scaleITLoad(plant, factor)
%SCALEITLOAD Plant with more or fewer servers on the same cooling equipment.
%   PLANT = SCALEITLOAD(PLANT, FACTOR) multiplies the number of servers by
%   FACTOR. Their thermal mass grows with them, and more cold plates in
%   parallel lower the thermal resistance. Cooling equipment is unchanged.

arguments
    plant (1,1) struct
    factor (1,1) double {mustBePositive}
end

plant.server.count = plant.server.count * factor;
plant.server.heatCapacity = plant.server.heatCapacity * factor;
plant.server.thermalResistance = plant.server.thermalResistance / factor;
end
