function detector = calibrateFaultDetector(healthy, plant)
%CALIBRATEFAULTDETECTOR Healthy values and alarm thresholds.
%   DETECTOR = CALIBRATEFAULTDETECTOR(HEALTHY) takes a cell array of result
%   tables of healthy equipment. The reference of each indicator is its median
%   over all of them. The alarm threshold is twice the largest filtered
%   deviation seen in these healthy runs, and at least 3 %.

arguments
    healthy cell
    plant (1,1) struct = plantParameters()
end

values = [];
valids = [];
for k = 1:numel(healthy)
    [value, valid] = healthIndicators(healthy{k}, plant);
    values = [values; value]; %#ok<AGROW>
    valids = [valids; valid]; %#ok<AGROW>
end

detector.reference = zeros(1, size(values, 2));
for k = 1:size(values, 2)
    assert(any(valids(:, k)), "An indicator has no valid healthy sample.");
    detector.reference(k) = median(values(valids(:, k) == 1, k));
end

% Thresholds from the same runs, with no alarm active
detector.threshold = inf(1, size(values, 2));
largest = zeros(1, size(values, 2));
for k = 1:numel(healthy)
    [~, deviation] = detectFaults(healthy{k}, detector, plant);
    largest = max(largest, max(abs(deviation), [], 1, 'omitnan'));
end
detector.threshold = max(2 * largest, 0.03);
end
