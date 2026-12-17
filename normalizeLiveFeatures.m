
function [normalizedFeatures, normalizedMask] = ...
    normalizeLiveFeatures(features, scaleFactors)

% Features must follow this order:
% MAV1 MAV2 RMS1 RMS2 WL1 WL2 ZC1 ZC2 SSC1 SSC2

    if size(features, 2) ~= 10
        error('Expected exactly 10 features (two EMG channels).');
    end

    if numel(scaleFactors) ~= 10
        error('Expected 10 independent normalization factors.');
    end

    normalizedFeatures = features;

    % Apply available factors independently.
    % NaN means that no calibration factor is available.
    normalizedMask = isfinite(scaleFactors);

    for k = 1:10
        if normalizedMask(k)
            normalizedFeatures(:,k) = ...
                features(:,k) .* scaleFactors(k);
        end
    end
end
