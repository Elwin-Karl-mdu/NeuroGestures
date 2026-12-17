
function features = ExtractFeatures(x, kZC, kSSC)

% EXTRACTFEATURES
% Extracts MAV, RMS, WL, ZC and SSC.
%
% kZC and kSSC are relative threshold coefficients.
%
% The thresholds are calculated separately for each
% channel using the RMS of the current window.

    % Amplitude-related features
    mav = MAV(x);
    rmsFeature = RMS(x);
    wl = WL(x);

    % Calculate window RMS for each channel
    windowRMS = sqrt(mean(x.^2, 1));

    % Adaptive thresholds
    thresholdZC = kZC .* windowRMS;
    thresholdSSC = kSSC .* windowRMS;

    % Crossing-related features
    zc = ZC(x, thresholdZC);
    ssc = SSC(x, thresholdSSC);

    % Final feature vector
    features = [mav, rmsFeature, wl, zc, ssc];

end
