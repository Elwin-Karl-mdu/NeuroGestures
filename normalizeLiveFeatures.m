
function [normalizedFeatures, normalizedMask] = ...
    normalizeLiveFeatures(features, scaleFactors, additiveOffsets)

% Feature order:
%  1-2   MAV1, MAV2
%  3-4   RMS1, RMS2
%  5-6   WL1, WL2
%  7-8   ZC1, ZC2
%  9-10  SSC1, SSC2
%  11    ChannelCorr
%  12    LogTotalEnergy
%  13-14 LogVar1, LogVar2
%  15-16 MDF1, MDF2
%  17-18 MNF1, MNF2
%  19    RatioMAV
%  20    RatioWL
%  21-22 SumRMS, DiffRMS
%  23-24 SumWL, DiffWL

    numFeatures = 24;

    if size(features, 2) ~= numFeatures
        error('Expected exactly 24 features.');
    end

    if numel(scaleFactors) ~= numFeatures
        error('Expected 24 scale factors.');
    end

    if numel(additiveOffsets) ~= numFeatures
        error('Expected 24 additive offsets.');
    end

    scaleFactors = reshape(scaleFactors, 1, []);
    additiveOffsets = reshape(additiveOffsets, 1, []);

    normalizedFeatures = features;

    normalizedMask = ...
        isfinite(scaleFactors) & isfinite(additiveOffsets);

    % Apply multiplicative scaling and additive offsets.
    for k = 1:numFeatures

        if normalizedMask(k)

            normalizedFeatures(:,k) = ...
                features(:,k) .* scaleFactors(k) ...
                + additiveOffsets(k);

        end

    end

    % Recalculate ratios using normalized MAV and WL values.
    % This accounts for independent channel scaling.

    epsVal = 1e-12;

    if all(normalizedMask(1:2))

        mav1 = normalizedFeatures(:,1);
        mav2 = normalizedFeatures(:,2);

        normalizedFeatures(:,19) = ...
            mav1 ./ (mav1 + mav2 + epsVal);

    end

    if all(normalizedMask(5:6))

        wl1 = normalizedFeatures(:,5);
        wl2 = normalizedFeatures(:,6);

        normalizedFeatures(:,20) = ...
            wl1 ./ (wl1 + wl2 + epsVal);

    end

end
